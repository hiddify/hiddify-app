#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>
#include <string>
#include <vector>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  void RegisterDesktopStatusChannel();
  // com.hiddify.app/opened_files: Dart takes the files opened with the app (opened_files.h).
  void RegisterOpenedFilesChannel();
  // The color of the window's icon tells the connection's status: "none" blue, "pending" amber, "ok"
  // green, "error" red (DesktopBadgeStatus in Dart). The taskbar button shows that icon too, unless
  // the app is pinned (TaskbarShowsFixedIcon): then the head of the logo's "i" on
  // it gets that color, or it gets a dot where the head can not be covered.
  void SetTaskbarStatus(const std::string& status);
  // Sets the icon of |taskbar_status_|, at the window's scale.
  void ApplyWindowIcon();
  // Sets the head or dot of |taskbar_status_| on the taskbar button, or takes it off when the button
  // shows the window's icon or the status is "none".
  void ApplyTaskbarDot();
  // Windows ends the session, or a setup closes the app through the Restart Manager.
  void EndSession(HWND hwnd);

  // Tells Dart the session ends ("endSession"), so the app exits as from the tray's Exit.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> session_channel_;
  bool ending_session_ = false;

  // Tells Dart ("opened") that another file was opened with the app while it runs.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> opened_files_channel_;
  // Global hotkeys (channel "com.hiddify.app/hotkeys"): Dart sends them all with "setHotkeys",
  // replacing the previous ones, and is told "pressed" with the id on WM_HOTKEY.
  void RegisterHotkeysChannel();
  // Registers |hotkeys| (a list of {id, key, modifiers}); returns the ids that failed.
  flutter::EncodableList SetHotkeys(const flutter::EncodableList& hotkeys);
  void UnregisterHotkeys();
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> hotkeys_channel_;
  std::vector<int> registered_hotkeys_;
  // The hotkeys Dart last sent: registered again when the keyboard layout changes, since a
  // letter or digit maps to the virtual key the layout gives its physical key.
  flutter::EncodableList hotkeys_;

  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  HICON window_icon_big_ = nullptr;
  HICON window_icon_small_ = nullptr;
  std::string taskbar_status_ = "none";
  ULONG taskbar_pins_watch_ = 0;  // WatchTaskbarPins
};

#endif  // RUNNER_FLUTTER_WINDOW_H_

