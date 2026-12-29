#include "game_alert_window.h"

#include <dwmapi.h>
#include <flutter_windows.h>
#include <objidl.h>
#include <windowsx.h>

#include <algorithm>
#include <string>

using std::max;
using std::min;

#pragma warning(push)
#pragma warning(disable : 4458)
#include <gdiplus.h>
#pragma warning(pop)

#include "resource.h"

namespace {

constexpr wchar_t kAlertClassName[] = L"HardStudy_GameAlertWindow_v1";
constexpr UINT_PTR kTopmostTimerId = 1;
constexpr UINT_PTR kPulseTimerId = 2;
constexpr DWORD kDwmCornerPreferenceAttr = 33;
constexpr DWORD kDwmCornerRound = 2;

Gdiplus::Color Argb(BYTE a, BYTE r, BYTE g, BYTE b) {
  return Gdiplus::Color(a, r, g, b);
}

void AddRoundedRect(Gdiplus::GraphicsPath& path, Gdiplus::RectF rect,
                    float radius) {
  float d = radius * 2.0f;
  if (d > rect.Width) d = rect.Width;
  if (d > rect.Height) d = rect.Height;
  path.AddArc(rect.X, rect.Y, d, d, 180.0f, 90.0f);
  path.AddArc(rect.X + rect.Width - d, rect.Y, d, d, 270.0f, 90.0f);
  path.AddArc(rect.X + rect.Width - d, rect.Y + rect.Height - d, d, d, 0.0f,
              90.0f);
  path.AddArc(rect.X, rect.Y + rect.Height - d, d, d, 90.0f, 90.0f);
  path.CloseFigure();
}

void FillRoundRect(Gdiplus::Graphics& g, Gdiplus::RectF rect, float radius,
                   const Gdiplus::Color& fill) {
  Gdiplus::GraphicsPath path;
  AddRoundedRect(path, rect, radius);
  Gdiplus::SolidBrush brush(fill);
  g.FillPath(&brush, &path);
}

void StrokeRoundRect(Gdiplus::Graphics& g, Gdiplus::RectF rect, float radius,
                     const Gdiplus::Color& stroke, float width) {
  Gdiplus::GraphicsPath path;
  AddRoundedRect(path, rect, radius);
  Gdiplus::Pen pen(stroke, width);
  g.DrawPath(&pen, &path);
}

}  // namespace

bool GameAlertWindow::class_registered_ = false;

GameAlertWindow::GameAlertWindow() = default;

GameAlertWindow::~GameAlertWindow() {
  CloseForce();
  if (gdiplus_token_ != 0) {
    Gdiplus::GdiplusShutdown(gdiplus_token_);
    gdiplus_token_ = 0;
  }
}

void GameAlertWindow::EnsureGdiplusStarted() {
  if (gdiplus_token_ != 0) {
    return;
  }
  Gdiplus::GdiplusStartupInput input;
  Gdiplus::GdiplusStartup(&gdiplus_token_, &input, nullptr);
}

void GameAlertWindow::EnsureClassRegistered() {
  if (class_registered_) {
    return;
  }
  WNDCLASSEXW wc = {};
  wc.cbSize = sizeof(WNDCLASSEXW);
  wc.style = CS_HREDRAW | CS_VREDRAW | CS_DROPSHADOW;
  wc.lpfnWndProc = &GameAlertWindow::StaticWndProc;
  wc.hInstance = ::GetModuleHandleW(nullptr);
  wc.hCursor = ::LoadCursorW(nullptr, IDC_ARROW);
  wc.hIcon = ::LoadIconW(wc.hInstance, MAKEINTRESOURCEW(IDI_APP_ICON));
  wc.lpszClassName = kAlertClassName;
  if (::RegisterClassExW(&wc) != 0 ||
      ::GetLastError() == ERROR_CLASS_ALREADY_EXISTS) {
    class_registered_ = true;
  }
}

int GameAlertWindow::Scale(int logical_px) const {
  return ::MulDiv(logical_px, static_cast<int>(dpi_), 96);
}

void GameAlertWindow::ComputeLayout() {
  drag_header_rect_ = {0, 0, width_, Scale(64)};

  const int pad_x = Scale(24);
  const int btn_w = width_ - pad_x * 2;
  const int primary_h = Scale(46);
  const int secondary_h = Scale(42);
  const int bottom_pad = Scale(20);
  const int gap = Scale(8);

  btn_proceed_rect_ = {pad_x, height_ - bottom_pad - secondary_h,
                       pad_x + btn_w, height_ - bottom_pad};
  btn_cancel_rect_ = {pad_x, btn_proceed_rect_.top - gap - primary_h,
                      pad_x + btn_w, btn_proceed_rect_.top - gap};
}

void GameAlertWindow::Show(HWND /*owner_or_null*/,
                           const GameAlertParams& params,
                           std::function<void(const std::string&)> on_decision) {
  EnsureGdiplusStarted();
  EnsureClassRegistered();

  // If already open, update content and bring back to top instead of stacking.
  if (IsVisible()) {
    if (on_decision_) {
      auto old_cb = std::move(on_decision_);
      on_decision_ = nullptr;
      old_cb("superseded");
    }
    params_ = params;
    on_decision_ = std::move(on_decision);
    choice_made_ = false;
    allow_os_close_ = false;
    pulse_ticks_ = 0;
    hover_btn_ = 0;
    pressed_btn_ = 0;
    BringToTopAndFocus();
    ::InvalidateRect(hwnd_, nullptr, FALSE);
    return;
  }

  params_ = params;
  on_decision_ = std::move(on_decision);
  choice_made_ = false;
  allow_os_close_ = false;
  pulse_ticks_ = 0;
  hover_btn_ = 0;
  pressed_btn_ = 0;

  // Target the active monitor under the cursor.
  POINT cursor_pt = {};
  ::GetCursorPos(&cursor_pt);
  HMONITOR monitor = ::MonitorFromPoint(cursor_pt, MONITOR_DEFAULTTONEAREST);
  MONITORINFO mi = {};
  mi.cbSize = sizeof(MONITORINFO);
  ::GetMonitorInfoW(monitor, &mi);

  dpi_ = FlutterDesktopGetDpiForMonitor(monitor);
  if (dpi_ == 0) {
    dpi_ = 96;
  }

  width_ = Scale(520);
  height_ = Scale(372);
  ComputeLayout();

  const int mon_w = mi.rcWork.right - mi.rcWork.left;
  const int mon_h = mi.rcWork.bottom - mi.rcWork.top;
  const int x = mi.rcWork.left + (mon_w - width_) / 2;
  const int y = mi.rcWork.top + static_cast<int>((mon_h - height_) * 0.32);

  hwnd_ = ::CreateWindowExW(
      WS_EX_TOPMOST | WS_EX_APPWINDOW, kAlertClassName,
      L"Hard Study 게이트키퍼 — 게임 실행 감지", WS_POPUP | WS_CLIPCHILDREN, x,
      y, width_, height_, nullptr, nullptr, ::GetModuleHandleW(nullptr), this);

  if (hwnd_ == nullptr) {
    CompleteDecision("cancelled");
    return;
  }

  // Request Windows 11 rounded corners via DWM.
  DWORD corner_pref = kDwmCornerRound;
  ::DwmSetWindowAttribute(hwnd_, kDwmCornerPreferenceAttr, &corner_pref,
                          sizeof(corner_pref));

  ::SetTimer(hwnd_, kTopmostTimerId, 250, nullptr);
  BringToTopAndFocus();
  ::MessageBeep(MB_ICONWARNING);
}

void GameAlertWindow::BringToTopAndFocus() {
  if (!IsVisible()) {
    return;
  }
  HWND fg = ::GetForegroundWindow();
  DWORD fg_thread = fg != nullptr ? ::GetWindowThreadProcessId(fg, nullptr) : 0;
  DWORD my_thread = ::GetCurrentThreadId();
  bool attached = false;
  if (fg_thread != 0 && fg_thread != my_thread) {
    attached = ::AttachThreadInput(fg_thread, my_thread, TRUE) != FALSE;
  }

  ::SetWindowPos(hwnd_, HWND_TOPMOST, 0, 0, 0, 0,
                 SWP_NOMOVE | SWP_NOSIZE | SWP_SHOWWINDOW);
  ::BringWindowToTop(hwnd_);
  ::SetForegroundWindow(hwnd_);
  ::SetFocus(hwnd_);

  if (attached) {
    ::AttachThreadInput(fg_thread, my_thread, FALSE);
  }
}

void GameAlertWindow::CloseForce() {
  if (hwnd_ != nullptr) {
    allow_os_close_ = true;
    choice_made_ = true;
    ::KillTimer(hwnd_, kTopmostTimerId);
    ::KillTimer(hwnd_, kPulseTimerId);
    HWND h = hwnd_;
    hwnd_ = nullptr;
    ::DestroyWindow(h);
  }
}

void GameAlertWindow::CompleteDecision(const std::string& decision) {
  if (choice_made_) {
    return;
  }
  choice_made_ = true;
  allow_os_close_ = true;
  auto cb = std::move(on_decision_);
  on_decision_ = nullptr;

  if (hwnd_ != nullptr) {
    ::KillTimer(hwnd_, kTopmostTimerId);
    ::KillTimer(hwnd_, kPulseTimerId);
    HWND h = hwnd_;
    hwnd_ = nullptr;
    ::DestroyWindow(h);
  }
  if (cb) {
    cb(decision);
  }
}

// static
LRESULT CALLBACK GameAlertWindow::StaticWndProc(HWND hwnd, UINT msg,
                                                WPARAM wparam, LPARAM lparam) {
  GameAlertWindow* self = nullptr;
  if (msg == WM_NCCREATE) {
    const auto* cs = reinterpret_cast<CREATESTRUCTW*>(lparam);
    self = static_cast<GameAlertWindow*>(cs->lpCreateParams);
    ::SetWindowLongPtrW(hwnd, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(self));
    self->hwnd_ = hwnd;
  } else {
    self = reinterpret_cast<GameAlertWindow*>(
        ::GetWindowLongPtrW(hwnd, GWLP_USERDATA));
  }
  if (self != nullptr) {
    return self->WndProc(hwnd, msg, wparam, lparam);
  }
  return ::DefWindowProcW(hwnd, msg, wparam, lparam);
}

LRESULT GameAlertWindow::WndProc(HWND hwnd, UINT msg, WPARAM wparam,
                                 LPARAM lparam) {
  switch (msg) {
    case WM_WINDOWPOSCHANGING: {
      if (!choice_made_) {
        auto* pos = reinterpret_cast<WINDOWPOS*>(lparam);
        if (pos != nullptr) {
          pos->hwndInsertAfter = HWND_TOPMOST;
          pos->flags &= ~SWP_HIDEWINDOW;
        }
      }
      return 0;
    }

    case WM_TIMER: {
      if (wparam == kTopmostTimerId && !choice_made_) {
        ::SetWindowPos(hwnd, HWND_TOPMOST, 0, 0, 0, 0,
                       SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE |
                           SWP_SHOWWINDOW);
        return 0;
      }
      if (wparam == kPulseTimerId) {
        if (pulse_ticks_ > 0) {
          pulse_ticks_--;
          ::InvalidateRect(hwnd, nullptr, FALSE);
        } else {
          ::KillTimer(hwnd, kPulseTimerId);
        }
        return 0;
      }
      break;
    }

    case WM_CLOSE: {
      if (!choice_made_ && !allow_os_close_) {
        pulse_ticks_ = 3;
        ::SetTimer(hwnd, kPulseTimerId, 140, nullptr);
        ::MessageBeep(MB_ICONHAND);
        ::InvalidateRect(hwnd, nullptr, FALSE);
        return 0;
      }
      break;
    }

    case WM_QUERYENDSESSION:
    case WM_ENDSESSION: {
      allow_os_close_ = true;
      choice_made_ = true;
      return TRUE;
    }

    case WM_ERASEBKGND:
      return 1;

    case WM_PAINT: {
      PAINTSTRUCT ps = {};
      HDC hdc = ::BeginPaint(hwnd, &ps);
      HDC mem_dc = ::CreateCompatibleDC(hdc);
      HBITMAP mem_bmp = ::CreateCompatibleBitmap(hdc, width_, height_);
      HGDIOBJ old_bmp = ::SelectObject(mem_dc, mem_bmp);
      Paint(mem_dc);
      ::BitBlt(hdc, 0, 0, width_, height_, mem_dc, 0, 0, SRCCOPY);
      ::SelectObject(mem_dc, old_bmp);
      ::DeleteObject(mem_bmp);
      ::DeleteDC(mem_dc);
      ::EndPaint(hwnd, &ps);
      return 0;
    }

    case WM_MOUSEMOVE: {
      POINT pt = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
      int next_hover = 0;
      if (::PtInRect(&btn_cancel_rect_, pt)) {
        next_hover = 1;
      } else if (::PtInRect(&btn_proceed_rect_, pt)) {
        next_hover = 2;
      }
      if (next_hover != hover_btn_) {
        hover_btn_ = next_hover;
        ::InvalidateRect(hwnd, nullptr, FALSE);
      }
      TRACKMOUSEEVENT tme = {};
      tme.cbSize = sizeof(tme);
      tme.dwFlags = TME_LEAVE;
      tme.hwndTrack = hwnd;
      ::TrackMouseEvent(&tme);
      return 0;
    }

    case WM_MOUSELEAVE: {
      if (hover_btn_ != 0 || pressed_btn_ != 0) {
        hover_btn_ = 0;
        pressed_btn_ = 0;
        ::InvalidateRect(hwnd, nullptr, FALSE);
      }
      return 0;
    }

    case WM_SETCURSOR: {
      POINT pt = {};
      ::GetCursorPos(&pt);
      ::ScreenToClient(hwnd, &pt);
      if (::PtInRect(&btn_cancel_rect_, pt) ||
          ::PtInRect(&btn_proceed_rect_, pt)) {
        ::SetCursor(::LoadCursorW(nullptr, IDC_HAND));
        return TRUE;
      }
      ::SetCursor(::LoadCursorW(nullptr, IDC_ARROW));
      return TRUE;
    }

    case WM_LBUTTONDOWN: {
      POINT pt = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
      if (::PtInRect(&btn_cancel_rect_, pt)) {
        pressed_btn_ = 1;
        ::InvalidateRect(hwnd, nullptr, FALSE);
        return 0;
      }
      if (::PtInRect(&btn_proceed_rect_, pt)) {
        pressed_btn_ = 2;
        ::InvalidateRect(hwnd, nullptr, FALSE);
        return 0;
      }
      if (::PtInRect(&drag_header_rect_, pt)) {
        ::ReleaseCapture();
        ::SendMessageW(hwnd, WM_NCLBUTTONDOWN, HTCAPTION, 0);
        return 0;
      }
      return 0;
    }

    case WM_LBUTTONUP: {
      POINT pt = {GET_X_LPARAM(lparam), GET_Y_LPARAM(lparam)};
      int was_pressed = pressed_btn_;
      pressed_btn_ = 0;
      if (was_pressed == 1 && ::PtInRect(&btn_cancel_rect_, pt)) {
        CompleteDecision("cancelled");
        return 0;
      }
      if (was_pressed == 2 && ::PtInRect(&btn_proceed_rect_, pt)) {
        CompleteDecision("proceeded");
        return 0;
      }
      ::InvalidateRect(hwnd, nullptr, FALSE);
      return 0;
    }

    case WM_DESTROY: {
      if (hwnd_ == hwnd) {
        hwnd_ = nullptr;
      }
      return 0;
    }
  }
  return ::DefWindowProcW(hwnd, msg, wparam, lparam);
}

void GameAlertWindow::Paint(HDC hdc) {
  Gdiplus::Graphics g(hdc);
  g.SetSmoothingMode(Gdiplus::SmoothingModeAntiAlias);
  g.SetTextRenderingHint(Gdiplus::TextRenderingHintClearTypeGridFit);

  const float w = static_cast<float>(width_);
  const float h = static_cast<float>(height_);
  const float pad_x = static_cast<float>(Scale(24));

  const Gdiplus::Color white = Argb(255, 255, 255, 255);
  const Gdiplus::Color primary = Argb(255, 29, 78, 216);      // #1D4ED8
  const Gdiplus::Color primary_hov = Argb(255, 30, 64, 175);  // #1E40AF
  const Gdiplus::Color flash_red = Argb(255, 220, 38, 38);    // #DC2626
  const Gdiplus::Color text_primary = Argb(255, 15, 23, 42);  // #0F172A
  const Gdiplus::Color text_sec = Argb(255, 71, 85, 105);     // #475569
  const Gdiplus::Color slate_bg = Argb(255, 248, 250, 252);   // #F8FAFC
  const Gdiplus::Color slate_bd = Argb(255, 203, 213, 225);   // #CBD5E1
  const Gdiplus::Color amber_bg = Argb(255, 255, 251, 235);   // #FFFBEB
  const Gdiplus::Color amber_bd = Argb(255, 253, 230, 138);   // #FDE68A
  const Gdiplus::Color amber_bar = Argb(255, 245, 158, 11);   // #F59E0B
  const Gdiplus::Color amber_tx = Argb(255, 180, 83, 9);      // #B45309
  const Gdiplus::Color emerald_tx = Argb(255, 5, 150, 105);   // #059669
  const Gdiplus::Color emerald_bg = Argb(255, 236, 253, 245); // #ECFDF5
  const Gdiplus::Color blue_bg = Argb(255, 239, 246, 255);    // #EFF6FF

  // Background surface
  Gdiplus::SolidBrush bg_brush(white);
  g.FillRectangle(&bg_brush, 0.0f, 0.0f, w, h);

  // Top 5px Cobalt accent strip
  Gdiplus::SolidBrush top_brush((pulse_ticks_ % 2 == 1) ? flash_red : primary);
  g.FillRectangle(&top_brush, 0.0f, 0.0f, w, static_cast<float>(Scale(5)));

  // Typography (scale points relative to DPI)
  const float s = static_cast<float>(dpi_) / 96.0f;
  Gdiplus::Font font_brand(L"Malgun Gothic", 10.5f, Gdiplus::FontStyleBold,
                           Gdiplus::UnitPoint);
  Gdiplus::Font font_sub(L"Malgun Gothic", 7.5f, Gdiplus::FontStyleBold,
                         Gdiplus::UnitPoint);
  Gdiplus::Font font_pill(L"Malgun Gothic", 8.0f, Gdiplus::FontStyleBold,
                          Gdiplus::UnitPoint);
  Gdiplus::Font font_head(L"Malgun Gothic", 13.5f, Gdiplus::FontStyleBold,
                          Gdiplus::UnitPoint);
  Gdiplus::Font font_game(L"Malgun Gothic", 12.0f, Gdiplus::FontStyleBold,
                          Gdiplus::UnitPoint);
  Gdiplus::Font font_mono(L"Consolas", 8.5f, Gdiplus::FontStyleBold,
                          Gdiplus::UnitPoint);
  Gdiplus::Font font_kpi_lbl(L"Malgun Gothic", 7.5f, Gdiplus::FontStyleRegular,
                             Gdiplus::UnitPoint);
  Gdiplus::Font font_kpi_val(L"Malgun Gothic", 10.5f, Gdiplus::FontStyleBold,
                             Gdiplus::UnitPoint);
  Gdiplus::Font font_nudge(L"Malgun Gothic", 8.8f, Gdiplus::FontStyleBold,
                           Gdiplus::UnitPoint);
  Gdiplus::Font font_btn(L"Malgun Gothic", 9.8f, Gdiplus::FontStyleBold,
                         Gdiplus::UnitPoint);

  Gdiplus::StringFormat sf_left;
  sf_left.SetAlignment(Gdiplus::StringAlignmentNear);
  sf_left.SetLineAlignment(Gdiplus::StringAlignmentCenter);
  sf_left.SetTrimming(Gdiplus::StringTrimmingEllipsisCharacter);
  sf_left.SetFormatFlags(Gdiplus::StringFormatFlagsNoWrap);

  Gdiplus::StringFormat sf_center;
  sf_center.SetAlignment(Gdiplus::StringAlignmentCenter);
  sf_center.SetLineAlignment(Gdiplus::StringAlignmentCenter);

  // Header: App icon + titles + top-right pill
  const int icon_size = Scale(36);
  HICON app_icon = static_cast<HICON>(::LoadImageW(
      ::GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
      icon_size, icon_size, LR_DEFAULTCOLOR));
  if (app_icon != nullptr) {
    ::DrawIconEx(hdc, static_cast<int>(pad_x), Scale(18), app_icon, icon_size,
                 icon_size, 0, nullptr, DI_NORMAL);
    ::DestroyIcon(app_icon);
  }

  Gdiplus::SolidBrush brush_primary(primary);
  Gdiplus::SolidBrush brush_tp(text_primary);
  Gdiplus::SolidBrush brush_ts(text_sec);
  Gdiplus::SolidBrush brush_white(white);
  Gdiplus::SolidBrush brush_amber_tx(amber_tx);
  Gdiplus::SolidBrush brush_emerald_tx(emerald_tx);

  g.DrawString(L"Hard Study 게이트키퍼", -1, &font_brand,
               Gdiplus::RectF(pad_x + Scale(46), 16.0f * s, 220.0f * s,
                              22.0f * s),
               &sf_left, &brush_tp);
  g.DrawString(L"CAMPUS PHYSICS LAB · 실시간 게임 감지", -1, &font_sub,
               Gdiplus::RectF(pad_x + Scale(46), 36.0f * s, 240.0f * s,
                              16.0f * s),
               &sf_left, &brush_ts);

  // Top-right pill
  const std::wstring pill_text = params_.is_preview
                                     ? L"미리보기 테스트 · 최상위 고정"
                                     : L"최상위 고정 · 선택 필수";
  Gdiplus::RectF pill_rect(w - pad_x - 166.0f * s, 22.0f * s, 166.0f * s,
                           24.0f * s);
  FillRoundRect(g, pill_rect, 12.0f * s,
                params_.is_preview ? blue_bg : amber_bg);
  StrokeRoundRect(g, pill_rect, 12.0f * s,
                  params_.is_preview ? Argb(255, 147, 197, 253) : amber_bd,
                  1.0f);
  g.DrawString(pill_text.c_str(), -1, &font_pill, pill_rect, &sf_center,
               params_.is_preview ? &brush_primary : &brush_amber_tx);

  // Hairline divider
  Gdiplus::Pen divider_pen(Argb(255, 226, 232, 240), 1.0f);
  g.DrawLine(&divider_pen, pad_x, 64.0f * s, w - pad_x, 64.0f * s);

  // Headline
  g.DrawString(L"잠깐! 지금 이 게임을 시작하시겠습니까?", -1, &font_head,
               Gdiplus::RectF(pad_x, 76.0f * s, w - pad_x * 2, 28.0f * s),
               &sf_left, &brush_tp);

  // Game info box
  Gdiplus::RectF game_box(pad_x, 110.0f * s, w - pad_x * 2, 46.0f * s);
  FillRoundRect(g, game_box, 10.0f * s, slate_bg);
  StrokeRoundRect(g, game_box, 10.0f * s, slate_bd, 1.0f);

  const std::wstring disp =
      params_.display_name.empty() ? params_.exe_name : params_.display_name;
  g.DrawString(disp.c_str(), -1, &font_game,
               Gdiplus::RectF(pad_x + 14.0f * s, 110.0f * s, 210.0f * s,
                              46.0f * s),
               &sf_left, &brush_tp);

  Gdiplus::RectF exe_pill(w - pad_x - 208.0f * s, 121.0f * s, 126.0f * s,
                          24.0f * s);
  FillRoundRect(g, exe_pill, 6.0f * s, white);
  StrokeRoundRect(g, exe_pill, 6.0f * s, slate_bd, 1.0f);
  g.DrawString(params_.exe_name.c_str(), -1, &font_mono, exe_pill, &sf_center,
               &brush_ts);

  Gdiplus::RectF det_pill(w - pad_x - 74.0f * s, 121.0f * s, 62.0f * s,
                          24.0f * s);
  FillRoundRect(g, det_pill, 6.0f * s, amber_bg);
  StrokeRoundRect(g, det_pill, 6.0f * s, amber_bd, 1.0f);
  g.DrawString(L"실행 감지", -1, &font_pill, det_pill, &sf_center,
               &brush_amber_tx);

  // 3 KPI Chips
  const float kpi_gap = 8.0f * s;
  const float kpi_w = (w - pad_x * 2 - kpi_gap * 2) / 3.0f;
  const float kpi_y = 166.0f * s;
  const float kpi_h = 46.0f * s;

  struct KpiItem {
    const wchar_t* label;
    std::wstring val;
    Gdiplus::Color bg;
    Gdiplus::Color bd;
    Gdiplus::Color fg;
  };
  const int run_total = params_.today_proceeded + params_.today_skipped;
  KpiItem kpis[3] = {
      {L"오늘 풀이", std::to_wstring(params_.today_solved) + L"문제", blue_bg,
       Argb(255, 191, 219, 254), primary},
      {L"방어 성공", std::to_wstring(params_.defended_count) + L"회", emerald_bg,
       Argb(255, 167, 243, 208), emerald_tx},
      {L"강행 · 도망", std::to_wstring(run_total) + L"회", amber_bg, amber_bd,
       amber_tx},
  };
  for (int i = 0; i < 3; ++i) {
    Gdiplus::RectF kr(pad_x + i * (kpi_w + kpi_gap), kpi_y, kpi_w, kpi_h);
    FillRoundRect(g, kr, 8.0f * s, kpis[i].bg);
    StrokeRoundRect(g, kr, 8.0f * s, kpis[i].bd, 1.0f);
    Gdiplus::SolidBrush val_brush(kpis[i].fg);
    g.DrawString(kpis[i].label, -1, &font_kpi_lbl,
                 Gdiplus::RectF(kr.X, kr.Y + 4.0f * s, kr.Width, 16.0f * s),
                 &sf_center, &brush_ts);
    g.DrawString(kpis[i].val.c_str(), -1, &font_kpi_val,
                 Gdiplus::RectF(kr.X, kr.Y + 19.0f * s, kr.Width, 22.0f * s),
                 &sf_center, &val_brush);
  }

  // Warm amber nudge box with 4px left accent bar
  Gdiplus::RectF nudge_rect(pad_x, 222.0f * s, w - pad_x * 2, 34.0f * s);
  FillRoundRect(g, nudge_rect, 7.0f * s, amber_bg);
  StrokeRoundRect(g, nudge_rect, 7.0f * s, amber_bd, 1.0f);
  Gdiplus::SolidBrush bar_brush(amber_bar);
  g.FillRectangle(&bar_brush, nudge_rect.X, nudge_rect.Y + 2.0f * s, 4.0f * s,
                  nudge_rect.Height - 4.0f * s);
  const std::wstring nudge =
      params_.nudge_message.empty()
          ? L"선택하지 않으면 창이 닫히지 않습니다. 딱 3문제만 먼저 풀어볼까요?"
          : params_.nudge_message;
  g.DrawString(nudge.c_str(), -1, &font_nudge,
               Gdiplus::RectF(nudge_rect.X + 12.0f * s, nudge_rect.Y,
                              nudge_rect.Width - 18.0f * s, nudge_rect.Height),
               &sf_left, &brush_amber_tx);

  // Primary CTA button (Study First / Defend)
  Gdiplus::RectF r_cancel(static_cast<float>(btn_cancel_rect_.left),
                          static_cast<float>(btn_cancel_rect_.top),
                          static_cast<float>(btn_cancel_rect_.right -
                                             btn_cancel_rect_.left),
                          static_cast<float>(btn_cancel_rect_.bottom -
                                             btn_cancel_rect_.top));
  FillRoundRect(g, r_cancel, 10.0f * s,
                hover_btn_ == 1 ? primary_hov : primary);
  g.DrawString(L"⚡ 퀴즈 1세트(3문제) 먼저 풀고 게임하겠다  [방어 성공]", -1,
               &font_btn, r_cancel, &sf_center, &brush_white);

  // Secondary button (Proceed Anyway)
  Gdiplus::RectF r_proceed(static_cast<float>(btn_proceed_rect_.left),
                           static_cast<float>(btn_proceed_rect_.top),
                           static_cast<float>(btn_proceed_rect_.right -
                                              btn_proceed_rect_.left),
                           static_cast<float>(btn_proceed_rect_.bottom -
                                              btn_proceed_rect_.top));
  FillRoundRect(g, r_proceed, 10.0f * s,
                hover_btn_ == 2 ? Argb(255, 254, 242, 242) : white);
  StrokeRoundRect(g, r_proceed, 10.0f * s,
                  hover_btn_ == 2 ? Argb(255, 252, 165, 165) : slate_bd, 1.2f);
  Gdiplus::SolidBrush proc_tx(hover_btn_ == 2 ? flash_red : text_sec);
  g.DrawString(L"통계 박제 감수하고 지금 그냥 게임하겠다  [강행 기록]", -1,
               &font_btn, r_proceed, &sf_center, &proc_tx);

  // Outer 2.5px border (flashes #DC2626 on blocked Alt+F4 / WM_CLOSE)
  Gdiplus::Pen border_pen((pulse_ticks_ % 2 == 1) ? flash_red : primary, 2.5f);
  g.DrawRectangle(&border_pen, 1.0f, 1.0f, w - 2.0f, h - 2.0f);
}
