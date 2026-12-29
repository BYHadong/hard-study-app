#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <string>

#include "game_alert_window.h"
#include "win32_window.h"

// A window that hosts a Flutter view with Windows startup registration and
// native taskbar system tray icon support.
class FlutterWindow : public Win32Window {
 public:
  explicit FlutterWindow(const flutter::DartProject& project,
                         bool start_in_background = false);
  virtual ~FlutterWindow();

  static bool EnsureWindowsStartupRegistered(std::wstring* out_command = nullptr);

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  void AddOrUpdateTrayIcon(const std::wstring& tooltip);
  void RemoveTrayIcon();
  void ShowTrayBalloon(const std::wstring& title, const std::wstring& message);
  void HideToTray(bool show_balloon);
  void RestoreFromTray();
  void ShowTrayContextMenu();
  flutter::EncodableMap BuildSystemStatusMap();

  flutter::DartProject project_;
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> system_channel_;
  std::unique_ptr<GameAlertWindow> game_alert_window_;

  bool start_in_background_ = false;
  bool allow_quit_ = false;
  bool tray_added_ = false;
  bool first_hide_balloon_shown_ = false;
  UINT taskbar_created_msg_ = 0;
  UINT show_window_msg_ = 0;
  std::wstring last_tooltip_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
