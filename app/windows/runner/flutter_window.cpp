#include "flutter_window.h"

#include <shellapi.h>

#include <algorithm>
#include <cwctype>
#include <optional>
#include <string>

#include "flutter/generated_plugin_registrant.h"
#include "resource.h"
#include "utils.h"

namespace {

constexpr UINT kTrayIconId = 1001;
constexpr UINT kWmTrayCallback = WM_APP + 201;

constexpr UINT kMenuOpenId = 40001;
constexpr UINT kMenuHideId = 40002;
constexpr UINT kMenuExitId = 40003;

constexpr wchar_t kRunKeyPath[] = L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
constexpr wchar_t kRunValueName[] = L"HardStudyApp";

std::wstring ToLowerCopy(const std::wstring& s) {
  std::wstring out = s;
  std::transform(out.begin(), out.end(), out.begin(),
                 [](wchar_t c) { return static_cast<wchar_t>(std::towlower(c)); });
  return out;
}

std::wstring Utf8ToWide(const std::string& utf8) {
  if (utf8.empty()) {
    return std::wstring();
  }
  int len = ::MultiByteToWideChar(CP_UTF8, 0, utf8.c_str(),
                                  static_cast<int>(utf8.size()), nullptr, 0);
  if (len <= 0) {
    return std::wstring();
  }
  std::wstring out(static_cast<size_t>(len), L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, utf8.c_str(),
                        static_cast<int>(utf8.size()), out.data(), len);
  return out;
}

std::string WideToUtf8(const std::wstring& wide) {
  if (wide.empty()) {
    return std::string();
  }
  int len = ::WideCharToMultiByte(CP_UTF8, 0, wide.c_str(),
                                  static_cast<int>(wide.size()), nullptr, 0,
                                  nullptr, nullptr);
  if (len <= 0) {
    return std::string();
  }
  std::string out(static_cast<size_t>(len), '\0');
  ::WideCharToMultiByte(CP_UTF8, 0, wide.c_str(),
                        static_cast<int>(wide.size()), out.data(), len, nullptr,
                        nullptr);
  return out;
}

std::wstring GetCurrentExePath() {
  wchar_t buf[MAX_PATH] = {0};
  DWORD len = ::GetModuleFileNameW(nullptr, buf, MAX_PATH);
  if (len == 0 || len >= MAX_PATH) {
    return std::wstring();
  }
  return std::wstring(buf, len);
}

std::wstring ReadExistingRunCommand() {
  HKEY key = nullptr;
  if (::RegOpenKeyExW(HKEY_CURRENT_USER, kRunKeyPath, 0, KEY_READ, &key) !=
      ERROR_SUCCESS) {
    return std::wstring();
  }
  DWORD type = 0;
  DWORD size_bytes = 0;
  LONG rc = ::RegQueryValueExW(key, kRunValueName, nullptr, &type, nullptr,
                               &size_bytes);
  std::wstring result;
  if (rc == ERROR_SUCCESS && (type == REG_SZ || type == REG_EXPAND_SZ) &&
      size_bytes > sizeof(wchar_t)) {
    std::wstring buf(size_bytes / sizeof(wchar_t), L'\0');
    if (::RegQueryValueExW(key, kRunValueName, nullptr, &type,
                           reinterpret_cast<LPBYTE>(buf.data()),
                           &size_bytes) == ERROR_SUCCESS) {
      size_t nul = buf.find(L'\0');
      if (nul != std::wstring::npos) {
        buf.resize(nul);
      }
      result = buf;
    }
  }
  ::RegCloseKey(key);
  return result;
}

bool IsDevBuildPath(const std::wstring& path) {
  std::wstring lower = ToLowerCopy(path);
  return lower.find(L"\\build\\windows\\") != std::wstring::npos ||
         lower.find(L"\\installer\\dist\\") != std::wstring::npos;
}

std::wstring ExtractExeFromCommand(const std::wstring& cmd) {
  if (cmd.empty()) {
    return std::wstring();
  }
  if (cmd.front() == L'"') {
    size_t close_quote = cmd.find(L'"', 1);
    if (close_quote != std::wstring::npos) {
      return cmd.substr(1, close_quote - 1);
    }
  }
  size_t space = cmd.find(L' ');
  return space == std::wstring::npos ? cmd : cmd.substr(0, space);
}

}  // namespace

// static
bool FlutterWindow::EnsureWindowsStartupRegistered(std::wstring* out_command) {
  std::wstring current_exe = GetCurrentExePath();
  std::wstring existing = ReadExistingRunCommand();

  // If we are running a developer build, preserve an existing valid user install entry.
  if (IsDevBuildPath(current_exe) && !existing.empty()) {
    std::wstring existing_exe = ExtractExeFromCommand(existing);
    if (!IsDevBuildPath(existing_exe) &&
        ::GetFileAttributesW(existing_exe.c_str()) != INVALID_FILE_ATTRIBUTES) {
      if (out_command != nullptr) {
        *out_command = existing;
      }
      return true;
    }
  }

  if (current_exe.empty()) {
    return false;
  }

  std::wstring desired = L"\"" + current_exe + L"\" --background";
  if (existing == desired) {
    if (out_command != nullptr) {
      *out_command = desired;
    }
    return true;
  }

  HKEY key = nullptr;
  LONG open_rc = ::RegCreateKeyExW(HKEY_CURRENT_USER, kRunKeyPath, 0, nullptr,
                                   REG_OPTION_NON_VOLATILE, KEY_SET_VALUE,
                                   nullptr, &key, nullptr);
  if (open_rc != ERROR_SUCCESS) {
    return false;
  }

  DWORD bytes = static_cast<DWORD>((desired.size() + 1) * sizeof(wchar_t));
  LONG set_rc = ::RegSetValueExW(
      key, kRunValueName, 0, REG_SZ,
      reinterpret_cast<const BYTE*>(desired.c_str()), bytes);
  ::RegCloseKey(key);

  if (set_rc == ERROR_SUCCESS && out_command != nullptr) {
    *out_command = desired;
  }
  return set_rc == ERROR_SUCCESS;
}

FlutterWindow::FlutterWindow(const flutter::DartProject& project,
                             bool start_in_background)
    : project_(project), start_in_background_(start_in_background) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  taskbar_created_msg_ = ::RegisterWindowMessageW(L"TaskbarCreated");
  show_window_msg_ = ::RegisterWindowMessageW(L"HardStudyApp_ShowMainWindow");

  AddOrUpdateTrayIcon(L"Hard Study — 백그라운드 학습·게임 감시 작동 중");

  system_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "hard_study/windows_system",
          &flutter::StandardMethodCodec::GetInstance());

  system_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        const std::string& method = call.method_name();
        if (method == "getSystemStatus" || method == "ensureStartupRegistered") {
          result->Success(flutter::EncodableValue(BuildSystemStatusMap()));
          return;
        }
        if (method == "hideToTray") {
          HideToTray(true);
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (method == "showFromTray") {
          RestoreFromTray();
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (method == "showGameAlert") {
          GameAlertParams params;
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args != nullptr) {
            auto read_str = [args](const char* key) -> std::wstring {
              auto it = args->find(flutter::EncodableValue(key));
              if (it != args->end()) {
                if (const auto* s = std::get_if<std::string>(&it->second)) {
                  return Utf8ToWide(*s);
                }
              }
              return std::wstring();
            };
            auto read_int = [args](const char* key) -> int {
              auto it = args->find(flutter::EncodableValue(key));
              if (it != args->end()) {
                if (const auto* v = std::get_if<int32_t>(&it->second)) {
                  return static_cast<int>(*v);
                }
                if (const auto* v64 = std::get_if<int64_t>(&it->second)) {
                  return static_cast<int>(*v64);
                }
              }
              return 0;
            };
            auto read_bool = [args](const char* key) -> bool {
              auto it = args->find(flutter::EncodableValue(key));
              if (it != args->end()) {
                if (const auto* b = std::get_if<bool>(&it->second)) {
                  return *b;
                }
              }
              return false;
            };
            params.display_name = read_str("display_name");
            params.exe_name = read_str("exe_name");
            params.nudge_message = read_str("nudge_message");
            params.today_solved = read_int("today_solved");
            params.today_skipped = read_int("today_skipped");
            params.defended_count = read_int("defended_count");
            params.today_proceeded = read_int("today_proceeded");
            params.is_preview = read_bool("is_preview");
          }
          if (!game_alert_window_) {
            game_alert_window_ = std::make_unique<GameAlertWindow>();
          }
          auto shared_result = std::shared_ptr<
              flutter::MethodResult<flutter::EncodableValue>>(
              std::move(result));
          game_alert_window_->Show(
              GetHandle(), params,
              [shared_result](const std::string& decision) {
                shared_result->Success(flutter::EncodableValue(decision));
              });
          return;
        }
        if (method == "playAudioFile") {
          std::wstring path;
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args != nullptr) {
            auto it = args->find(flutter::EncodableValue("path"));
            if (it != args->end()) {
              if (const auto* s = std::get_if<std::string>(&it->second)) {
                path = Utf8ToWide(*s);
              }
            }
          }
          int duration_ms = 0;
          int err_code = 0;
          bool ok = PlayNativeAudio(path, &duration_ms, &err_code);
          flutter::EncodableMap resp;
          resp[flutter::EncodableValue("ok")] = flutter::EncodableValue(ok);
          resp[flutter::EncodableValue("duration_ms")] =
              flutter::EncodableValue(duration_ms);
          resp[flutter::EncodableValue("error_code")] =
              flutter::EncodableValue(err_code);
          result->Success(flutter::EncodableValue(resp));
          return;
        }
        if (method == "stopAudioFile") {
          StopNativeAudio();
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (method == "getAudioPlaybackStatus") {
          bool playing = false;
          std::string mode = "stopped";
          if (!active_mci_alias_.empty()) {
            wchar_t ret[64] = {0};
            std::wstring cmd = L"status " + active_mci_alias_ + L" mode";
            if (::mciSendStringW(cmd.c_str(), ret, 63, nullptr) == 0) {
              mode = WideToUtf8(std::wstring(ret));
              playing = (mode == "playing");
            }
          }
          flutter::EncodableMap resp;
          resp[flutter::EncodableValue("playing")] =
              flutter::EncodableValue(playing);
          resp[flutter::EncodableValue("mode")] = flutter::EncodableValue(mode);
          result->Success(flutter::EncodableValue(resp));
          return;
        }
        if (method == "getNativeMicDeviceCount") {
          result->Success(flutter::EncodableValue(MicRecorder::GetDeviceCount()));
          return;
        }
        if (method == "openMicPrivacySettings") {
          ::ShellExecuteW(nullptr, L"open", L"ms-settings:privacy-microphone",
                          nullptr, nullptr, SW_SHOWNORMAL);
          result->Success(flutter::EncodableValue(true));
          return;
        }
        if (method == "startNativeMicRecording") {
          std::wstring wav_path;
          int max_seconds = 15;
          double silence_timeout_sec = 2.0;
          double no_speech_timeout_sec = 6.0;
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args != nullptr) {
            auto it_p = args->find(flutter::EncodableValue("output_path"));
            if (it_p != args->end()) {
              if (const auto* s = std::get_if<std::string>(&it_p->second)) {
                wav_path = Utf8ToWide(*s);
              }
            }
            auto it_m = args->find(flutter::EncodableValue("max_seconds"));
            if (it_m != args->end()) {
              if (const auto* v = std::get_if<int32_t>(&it_m->second)) {
                max_seconds = static_cast<int>(*v);
              }
            }
            auto it_s = args->find(flutter::EncodableValue("silence_timeout_sec"));
            if (it_s != args->end()) {
              if (const auto* d = std::get_if<double>(&it_s->second)) {
                silence_timeout_sec = *d;
              }
            }
            auto it_n =
                args->find(flutter::EncodableValue("no_speech_timeout_sec"));
            if (it_n != args->end()) {
              if (const auto* d = std::get_if<double>(&it_n->second)) {
                no_speech_timeout_sec = *d;
              }
            }
          }
          if (!mic_recorder_) {
            mic_recorder_ = std::make_unique<MicRecorder>();
          }
          int err_code = 0;
          bool ok = mic_recorder_->Start(wav_path, max_seconds,
                                         silence_timeout_sec,
                                         no_speech_timeout_sec, &err_code);
          flutter::EncodableMap resp;
          resp[flutter::EncodableValue("ok")] = flutter::EncodableValue(ok);
          resp[flutter::EncodableValue("error_code")] =
              flutter::EncodableValue(err_code);
          resp[flutter::EncodableValue("device_count")] =
              flutter::EncodableValue(MicRecorder::GetDeviceCount());
          result->Success(flutter::EncodableValue(resp));
          return;
        }
        if (method == "pollNativeMicRecording") {
          MicPollStatus st;
          if (mic_recorder_) {
            st = mic_recorder_->Poll();
          }
          result->Success(flutter::EncodableValue(MicPollToMap(st)));
          return;
        }
        if (method == "stopNativeMicRecording") {
          MicPollStatus st;
          if (mic_recorder_) {
            st = mic_recorder_->Stop();
          }
          result->Success(flutter::EncodableValue(MicPollToMap(st)));
          return;
        }
        if (method == "updateTrayTooltip") {
          const auto* args =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (args != nullptr) {
            auto it = args->find(flutter::EncodableValue("tooltip"));
            if (it != args->end()) {
              const auto* tip = std::get_if<std::string>(&it->second);
              if (tip != nullptr && !tip->empty()) {
                AddOrUpdateTrayIcon(Utf8ToWide(*tip));
              }
            }
          }
          result->Success(flutter::EncodableValue(true));
          return;
        }
        result->NotImplemented();
      });

  flutter_controller_->engine()->SetNextFrameCallback([this]() {
    if (start_in_background_) {
      ::ShowWindow(GetHandle(), SW_HIDE);
      ShowTrayBalloon(
          L"Hard Study 백그라운드 작동 중",
          L"PC 시작과 함께 게임·웹 학습 게이트 감시가 자동으로 활성화되었습니다.");
    } else {
      ::ShowWindow(GetHandle(), SW_MAXIMIZE);
      ::SetForegroundWindow(GetHandle());
    }
  });

  flutter_controller_->ForceRedraw();
  return true;
}

void FlutterWindow::OnDestroy() {
  StopNativeAudio();
  mic_recorder_.reset();
  game_alert_window_.reset();
  RemoveTrayIcon();
  system_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::AddOrUpdateTrayIcon(const std::wstring& tooltip) {
  last_tooltip_ = tooltip;
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof(NOTIFYICONDATAW);
  nid.hWnd = GetHandle();
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP;
  nid.uCallbackMessage = kWmTrayCallback;
  nid.hIcon = ::LoadIconW(::GetModuleHandleW(nullptr),
                          MAKEINTRESOURCEW(IDI_APP_ICON));
  if (nid.hIcon == nullptr) {
    nid.hIcon = ::LoadIconW(nullptr, IDI_APPLICATION);
  }
  wcsncpy_s(nid.szTip, tooltip.c_str(), _TRUNCATE);

  if (!tray_added_) {
    tray_added_ = ::Shell_NotifyIconW(NIM_ADD, &nid) == TRUE;
    if (tray_added_) {
      nid.uVersion = NOTIFYICON_VERSION_4;
      ::Shell_NotifyIconW(NIM_SETVERSION, &nid);
    }
  } else {
    ::Shell_NotifyIconW(NIM_MODIFY, &nid);
  }
}

void FlutterWindow::RemoveTrayIcon() {
  if (!tray_added_) {
    return;
  }
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof(NOTIFYICONDATAW);
  nid.hWnd = GetHandle();
  nid.uID = kTrayIconId;
  ::Shell_NotifyIconW(NIM_DELETE, &nid);
  tray_added_ = false;
}

void FlutterWindow::ShowTrayBalloon(const std::wstring& title,
                                    const std::wstring& message) {
  if (!tray_added_) {
    return;
  }
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof(NOTIFYICONDATAW);
  nid.hWnd = GetHandle();
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_INFO;
  nid.dwInfoFlags = NIIF_INFO;
  wcsncpy_s(nid.szInfoTitle, title.c_str(), _TRUNCATE);
  wcsncpy_s(nid.szInfo, message.c_str(), _TRUNCATE);
  ::Shell_NotifyIconW(NIM_MODIFY, &nid);
}

void FlutterWindow::HideToTray(bool show_balloon) {
  ::ShowWindow(GetHandle(), SW_HIDE);
  if (show_balloon && !first_hide_balloon_shown_) {
    first_hide_balloon_shown_ = true;
    ShowTrayBalloon(
        L"트레이에서 계속 감시 중",
        L"창을 닫아도 게임·웹 학습 게이트 감시가 백그라운드에서 계속 작동합니다. 트레이 아이콘을 클릭하면 다시 열립니다.");
  }
}

void FlutterWindow::RestoreFromTray() {
  HWND hwnd = GetHandle();
  ::ShowWindow(hwnd, SW_SHOW);
  if (::IsIconic(hwnd)) {
    ::ShowWindow(hwnd, SW_RESTORE);
  } else {
    ::ShowWindow(hwnd, SW_MAXIMIZE);
  }
  ::SetForegroundWindow(hwnd);
}

void FlutterWindow::ShowTrayContextMenu() {
  HWND hwnd = GetHandle();
  HMENU menu = ::CreatePopupMenu();
  if (menu == nullptr) {
    return;
  }

  ::AppendMenuW(menu, MF_STRING | MF_GRAYED, 0,
                L"● Hard Study 백그라운드 감시 작동 중");
  ::AppendMenuW(menu, MF_STRING | MF_GRAYED, 0,
                L"   Windows 시작 프로그램: 강제 활성 고정");
  ::AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  ::AppendMenuW(menu, MF_STRING, kMenuOpenId, L"Hard Study 대시보드 열기");
  ::SetMenuDefaultItem(menu, kMenuOpenId, FALSE);
  ::AppendMenuW(menu, MF_STRING, kMenuHideId,
                L"창 숨기기 (백그라운드 유지)");
  ::AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  ::AppendMenuW(menu, MF_STRING, kMenuExitId,
                L"감시 일시 종료 (재부팅 시 자동 복구)");

  POINT pt = {};
  ::GetCursorPos(&pt);
  ::SetForegroundWindow(hwnd);
  UINT cmd = ::TrackPopupMenu(
      menu, TPM_RIGHTBUTTON | TPM_NONOTIFY | TPM_RETURNCMD, pt.x, pt.y, 0,
      hwnd, nullptr);
  ::PostMessageW(hwnd, WM_NULL, 0, 0);
  ::DestroyMenu(menu);

  if (cmd == kMenuOpenId) {
    RestoreFromTray();
  } else if (cmd == kMenuHideId) {
    HideToTray(false);
  } else if (cmd == kMenuExitId) {
    int ans = ::MessageBoxW(
        hwnd,
        L"Hard Study 백그라운드 감시를 일시적으로 종료할까요?\n\nPC를 다시 시작하면 Windows 시작 프로그램 정책에 의해 자동으로 다시 실행됩니다.",
        L"Hard Study App — 감시 일시 종료",
        MB_YESNO | MB_ICONWARNING | MB_DEFBUTTON2);
    if (ans == IDYES) {
      allow_quit_ = true;
      ::DestroyWindow(hwnd);
    }
  }
}

flutter::EncodableMap FlutterWindow::MicPollToMap(const MicPollStatus& st) {
  flutter::EncodableMap map;
  map[flutter::EncodableValue("recording")] =
      flutter::EncodableValue(st.recording);
  map[flutter::EncodableValue("completed")] =
      flutter::EncodableValue(st.completed);
  map[flutter::EncodableValue("speech_detected")] =
      flutter::EncodableValue(st.speech_detected);
  map[flutter::EncodableValue("silence_elapsed_sec")] =
      flutter::EncodableValue(st.silence_elapsed_sec);
  map[flutter::EncodableValue("live_level")] =
      flutter::EncodableValue(st.live_level);
  map[flutter::EncodableValue("mic_level")] =
      flutter::EncodableValue(st.mic_level);
  map[flutter::EncodableValue("low_volume_warning")] =
      flutter::EncodableValue(st.low_volume_warning);
  map[flutter::EncodableValue("stop_reason")] =
      flutter::EncodableValue(st.stop_reason);
  map[flutter::EncodableValue("wav_path")] =
      flutter::EncodableValue(WideToUtf8(st.wav_path));
  return map;
}

void FlutterWindow::StopNativeAudio() {
  ::PlaySoundW(nullptr, nullptr, 0);
  if (!active_mci_alias_.empty()) {
    std::wstring stop_cmd = L"stop " + active_mci_alias_;
    std::wstring close_cmd = L"close " + active_mci_alias_;
    ::mciSendStringW(stop_cmd.c_str(), nullptr, 0, nullptr);
    ::mciSendStringW(close_cmd.c_str(), nullptr, 0, nullptr);
    active_mci_alias_.clear();
  }
}

bool FlutterWindow::PlayNativeAudio(const std::wstring& path,
                                    int* out_duration_ms, int* out_err) {
  StopNativeAudio();
  if (out_duration_ms != nullptr) {
    *out_duration_ms = 0;
  }
  if (out_err != nullptr) {
    *out_err = 0;
  }

  if (path.empty() ||
      ::GetFileAttributesW(path.c_str()) == INVALID_FILE_ATTRIBUTES) {
    if (out_err != nullptr) {
      *out_err = ERROR_FILE_NOT_FOUND;
    }
    return false;
  }

  const std::wstring alias = L"hs_tts_" + std::to_wstring(++mci_seq_);
  const std::wstring open_cmd =
      L"open \"" + path + L"\" type mpegvideo alias " + alias;
  MCIERROR rc = ::mciSendStringW(open_cmd.c_str(), nullptr, 0, nullptr);
  if (rc != 0) {
    const std::wstring close_cmd = L"close " + alias;
    ::mciSendStringW(close_cmd.c_str(), nullptr, 0, nullptr);
    if (out_err != nullptr) {
      *out_err = static_cast<int>(rc);
    }
    return false;
  }

  const std::wstring fmt_cmd = L"set " + alias + L" time format milliseconds";
  ::mciSendStringW(fmt_cmd.c_str(), nullptr, 0, nullptr);

  wchar_t len_buf[64] = {0};
  const std::wstring len_cmd = L"status " + alias + L" length";
  if (::mciSendStringW(len_cmd.c_str(), len_buf, 63, nullptr) == 0 &&
      out_duration_ms != nullptr) {
    *out_duration_ms = _wtoi(len_buf);
  }

  const std::wstring play_cmd = L"play " + alias;
  rc = ::mciSendStringW(play_cmd.c_str(), nullptr, 0, nullptr);
  if (rc != 0) {
    const std::wstring close_cmd = L"close " + alias;
    ::mciSendStringW(close_cmd.c_str(), nullptr, 0, nullptr);
    if (out_err != nullptr) {
      *out_err = static_cast<int>(rc);
    }
    return false;
  }

  active_mci_alias_ = alias;
  return true;
}

flutter::EncodableMap FlutterWindow::BuildSystemStatusMap() {
  std::wstring startup_cmd;
  bool registered = EnsureWindowsStartupRegistered(&startup_cmd);
  flutter::EncodableMap map;
  map[flutter::EncodableValue("supported")] = flutter::EncodableValue(true);
  map[flutter::EncodableValue("startup_registered")] =
      flutter::EncodableValue(registered);
  map[flutter::EncodableValue("startup_locked")] =
      flutter::EncodableValue(true);
  map[flutter::EncodableValue("startup_command")] =
      flutter::EncodableValue(WideToUtf8(startup_cmd));
  map[flutter::EncodableValue("tray_active")] =
      flutter::EncodableValue(tray_added_);
  map[flutter::EncodableValue("started_in_background")] =
      flutter::EncodableValue(start_in_background_);
  map[flutter::EncodableValue("close_to_tray")] =
      flutter::EncodableValue(true);
  return map;
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Handle close-to-tray, OS shutdown, single-instance wakeup, taskbar restart,
  // and system tray callbacks BEFORE passing to Flutter plugins.
  if (message == WM_CLOSE && !allow_quit_) {
    HideToTray(true);
    return 0;
  }
  if (message == WM_QUERYENDSESSION || message == WM_ENDSESSION) {
    allow_quit_ = true;
  }
  if (show_window_msg_ != 0 && message == show_window_msg_) {
    RestoreFromTray();
    return 0;
  }
  if (taskbar_created_msg_ != 0 && message == taskbar_created_msg_) {
    tray_added_ = false;
    AddOrUpdateTrayIcon(
        last_tooltip_.empty()
            ? L"Hard Study — 백그라운드 학습·게임 감시 작동 중"
            : last_tooltip_);
    return 0;
  }
  if (message == kWmTrayCallback) {
    const UINT evt = LOWORD(lparam);
    if (evt == WM_LBUTTONUP || evt == WM_LBUTTONDBLCLK ||
        evt == NIN_BALLOONUSERCLICK) {
      RestoreFromTray();
      return 0;
    }
    if (evt == WM_RBUTTONUP || evt == WM_CONTEXTMENU) {
      ShowTrayContextMenu();
      return 0;
    }
  }

  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
