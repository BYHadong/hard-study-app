#ifndef RUNNER_GAME_ALERT_WINDOW_H_
#define RUNNER_GAME_ALERT_WINDOW_H_

#include <windows.h>

#include <functional>
#include <string>

struct GameAlertParams {
  std::wstring display_name;
  std::wstring exe_name;
  int today_solved = 0;
  int today_skipped = 0;
  int defended_count = 0;
  int today_proceeded = 0;
  std::wstring nudge_message;
  bool is_preview = false;
};

// Frameless Campus Physics Lab GDI+ & DWM Always-On-Top game confirmation
// dialog modeled after PowerToys / system-level modal prompts.
class GameAlertWindow {
 public:
  GameAlertWindow();
  ~GameAlertWindow();

  GameAlertWindow(const GameAlertWindow&) = delete;
  GameAlertWindow& operator=(const GameAlertWindow&) = delete;

  // Shows or updates the alert window asynchronously. Only one alert instance
  // is shown at a time; invoking while open updates its content and re-asserts
  // Always-On-Top z-order.
  void Show(HWND owner_or_null, const GameAlertParams& params,
            std::function<void(const std::string&)> on_decision);

  void CloseForce();
  bool IsVisible() const { return hwnd_ != nullptr && ::IsWindow(hwnd_); }

 private:
  static LRESULT CALLBACK StaticWndProc(HWND hwnd, UINT msg, WPARAM wparam,
                                        LPARAM lparam);
  LRESULT WndProc(HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam);

  void EnsureClassRegistered();
  void EnsureGdiplusStarted();
  void ComputeLayout();
  void BringToTopAndFocus();
  void Paint(HDC hdc);
  void CompleteDecision(const std::string& decision);
  int Scale(int logical_px) const;

  HWND hwnd_ = nullptr;
  UINT dpi_ = 96;
  int width_ = 520;
  int height_ = 372;

  GameAlertParams params_;
  std::function<void(const std::string&)> on_decision_;

  bool choice_made_ = false;
  bool allow_os_close_ = false;
  int pulse_ticks_ = 0;
  int hover_btn_ = 0;  // 0 none, 1 cancel (study), 2 proceed (game)
  int pressed_btn_ = 0;

  RECT drag_header_rect_ = {};
  RECT btn_cancel_rect_ = {};
  RECT btn_proceed_rect_ = {};

  ULONG_PTR gdiplus_token_ = 0;
  static bool class_registered_;
};

#endif  // RUNNER_GAME_ALERT_WINDOW_H_
