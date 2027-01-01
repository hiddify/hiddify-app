#include "flutter_window.h"

#include <flutter/method_channel.h>
#include <flutter/plugin_registrar_windows.h>
#include <flutter/standard_method_codec.h>
#include <flutter_windows.h>
#include <shobjidl.h>
#include <wrl/client.h>

#include <optional>
#include <string>

#include "flutter/generated_plugin_registrant.h"
#include "opened_files.h"
#include "resource.h"
#include "taskbar_pin.h"

namespace {

// Replaces |*icon|, which this window owns, once nothing uses it any more.
void ReplaceIcon(HICON* icon, HICON replacement) {
  if (*icon) {
    DestroyIcon(*icon);
  }
  *icon = replacement;
}

// The taskbar made this window's button: when the window is first shown, shown again after it was
// hidden, or when Explorer restarts. A dot set before is gone, or was refused.
UINT TaskbarButtonCreatedMessage() {
  static const UINT message = RegisterWindowMessageW(L"TaskbarButtonCreated");
  return message;
}

// A shortcut was pinned to the taskbar or unpinned (WatchTaskbarPins). The plugins use WM_USER messages.
constexpr UINT kTaskbarPinsChanged = WM_APP + 0x484;

constexpr UINT_PTR kEndSessionTimer = 0x4844;  // "HD"
// Dart's exit waits up to 2 s for the connection to stop; the core stops within a few more.
constexpr UINT kEndSessionTimeoutMs = 5000;

#ifndef MOD_NOREPEAT
#define MOD_NOREPEAT 0x4000
#endif

// The scan codes (set 1) of the keys at the places of "A".."Z" and "0".."9" on a US keyboard.
constexpr UINT kLetterScanCodes[26] = {
    0x1E, 0x30, 0x2E, 0x20, 0x12, 0x21, 0x22, 0x23, 0x17, 0x24, 0x25, 0x26, 0x32,  // A..M
    0x31, 0x18, 0x19, 0x10, 0x13, 0x1F, 0x14, 0x16, 0x2F, 0x11, 0x2D, 0x15, 0x2C,  // N..Z
};
constexpr UINT kDigitScanCodes[10] = {0x0B, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07, 0x08, 0x09, 0x0A};

// The keyboard layout the user types with now: the foreground window's, as a hotkey is pressed in
// whichever app has the focus; this thread's own when there is none.
HKL ActiveKeyboardLayout() {
  HWND foreground = GetForegroundWindow();
  const DWORD thread = foreground ? GetWindowThreadProcessId(foreground, nullptr) : 0;
  return GetKeyboardLayout(thread);
}

// The virtual key of a hotkey's key: "A".."Z", "0".."9", "F1".."F12" or "Space"; 0 for any other.
// A letter or digit names the key at that place on a US keyboard, as the app records the physical
// key (Hotkey.keyOf) and macOS registers it: its virtual key is the one the active layout gives
// that key, so on AZERTY "Q" is the key labelled A, the one the user pressed.
UINT HotkeyVirtualKey(const std::string& key) {
  if (key.size() == 1) {
    const char c = key[0];
    UINT scan_code = 0;
    if (c >= 'A' && c <= 'Z') {
      scan_code = kLetterScanCodes[c - 'A'];
    } else if (c >= '0' && c <= '9') {
      scan_code = kDigitScanCodes[c - '0'];
    } else {
      return 0;
    }
    return MapVirtualKeyExW(scan_code, MAPVK_VSC_TO_VK, ActiveKeyboardLayout());
  }
  if (key == "Space") {
    return VK_SPACE;
  }
  if (key.size() <= 3 && key[0] == 'F') {
    int n = 0;
    for (size_t i = 1; i < key.size(); ++i) {
      if (key[i] < '0' || key[i] > '9') {
        return 0;
      }
      n = n * 10 + (key[i] - '0');
    }
    if (n >= 1 && n <= 12) {
      return VK_F1 + n - 1;
    }
  }
  return 0;
}

// The MOD_* flag of a hotkey modifier: "ctrl", "alt", "shift" or "meta" (the Windows key).
UINT HotkeyModifier(const std::string& name) {
  if (name == "ctrl") return MOD_CONTROL;
  if (name == "alt") return MOD_ALT;
  if (name == "shift") return MOD_SHIFT;
  if (name == "meta") return MOD_WIN;
  return 0;
}

const flutter::EncodableValue* MapValue(const flutter::EncodableMap& map, const char* key) {
  auto it = map.find(flutter::EncodableValue(key));
  return it == map.end() ? nullptr : &it->second;
}

// Dart's int arrives as int32 when it fits, else as int64.
std::optional<int64_t> EncodableInt(const flutter::EncodableValue* value) {
  if (!value) return std::nullopt;
  if (const auto* v = std::get_if<int32_t>(value)) return *v;
  if (const auto* v = std::get_if<int64_t>(value)) return *v;
  return std::nullopt;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {
  ReplaceIcon(&window_icon_big_, nullptr);
  ReplaceIcon(&window_icon_small_, nullptr);
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());
  RegisterDesktopStatusChannel();
  RegisterOpenedFilesChannel();
  session_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "com.hiddify.app/session",
          &flutter::StandardMethodCodec::GetInstance());
  RegisterHotkeysChannel();
  // Explorer runs unelevated: Windows drops its message to an app started as administrator.
  ChangeWindowMessageFilterEx(GetHandle(), TaskbarButtonCreatedMessage(), MSGFLT_ALLOW, nullptr);
  taskbar_pins_watch_ = WatchTaskbarPins(GetHandle(), kTaskbarPinsChanged);

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    // this->Show(); window_manager hidden at launch
    "";
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::RegisterDesktopStatusChannel() {
  auto channel = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "com.hiddify.app/desktop_status",
      &flutter::StandardMethodCodec::GetInstance());

  channel->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() == "setStatus" ||
            call.method_name() == "setConnected") {
          std::string status = "none";
          if (const auto* args =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            if (call.method_name() == "setStatus") {
              auto it = args->find(flutter::EncodableValue("status"));
              if (it != args->end()) {
                if (const auto* s = std::get_if<std::string>(&it->second)) {
                  status = *s;
                }
              }
            } else {
              auto it = args->find(flutter::EncodableValue("connected"));
              if (it != args->end()) {
                if (const auto* flag = std::get_if<bool>(&it->second)) {
                  status = *flag ? "ok" : "none";
                }
              }
            }
          }
          SetTaskbarStatus(status);
          result->Success();
          return;
        }
        result->NotImplemented();
      });

  // Channel keeps itself alive via the engine messenger; release local unique_ptr
  // ownership after installing the handler by leaking intentionally into engine.
  channel.release();
}

void FlutterWindow::RegisterOpenedFilesChannel() {
  opened_files_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "com.hiddify.app/opened_files",
          &flutter::StandardMethodCodec::GetInstance());
  opened_files_channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() != "take") {
          result->NotImplemented();
          return;
        }
        flutter::EncodableList files;
        for (const auto& path : TakeOpenedFiles()) {
          files.push_back(flutter::EncodableValue(flutter::EncodableMap{
              {flutter::EncodableValue("path"), flutter::EncodableValue(path)},
          }));
        }
        result->Success(flutter::EncodableValue(files));
      });
}

void FlutterWindow::RegisterHotkeysChannel() {
  hotkeys_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "com.hiddify.app/hotkeys",
          &flutter::StandardMethodCodec::GetInstance());
  hotkeys_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result) {
        if (call.method_name() != "setHotkeys") {
          result->NotImplemented();
          return;
        }
        static const flutter::EncodableList kNone;
        const auto* hotkeys = call.arguments()
                                  ? std::get_if<flutter::EncodableList>(call.arguments())
                                  : nullptr;
        result->Success(flutter::EncodableValue(SetHotkeys(hotkeys ? *hotkeys : kNone)));
      });
}

flutter::EncodableList FlutterWindow::SetHotkeys(const flutter::EncodableList& hotkeys) {
  UnregisterHotkeys();
  if (&hotkeys != &hotkeys_) {
    hotkeys_ = hotkeys;
  }
  flutter::EncodableList failed;
  HWND hwnd = GetHandle();
  for (const auto& item : hotkeys_) {
    const auto* map = std::get_if<flutter::EncodableMap>(&item);
    if (!map) {
      continue;
    }
    const auto id = EncodableInt(MapValue(*map, "id"));
    if (!id) {
      continue;
    }
    UINT virtual_key = 0;
    if (const auto* key_value = MapValue(*map, "key")) {
      if (const auto* key = std::get_if<std::string>(key_value)) {
        virtual_key = HotkeyVirtualKey(*key);
      }
    }
    UINT modifiers = 0;
    if (const auto* modifiers_value = MapValue(*map, "modifiers")) {
      if (const auto* names = std::get_if<flutter::EncodableList>(modifiers_value)) {
        for (const auto& name : *names) {
          if (const auto* s = std::get_if<std::string>(&name)) {
            modifiers |= HotkeyModifier(*s);
          }
        }
      }
    }
    // RegisterHotKey fails when another app (or this one) holds the combination. Application
    // hotkey ids are 0x0000 to 0xBFFF.
    if (!hwnd || virtual_key == 0 || modifiers == 0 || *id < 0 || *id > 0xBFFF ||
        !RegisterHotKey(hwnd, static_cast<int>(*id), modifiers | MOD_NOREPEAT, virtual_key)) {
      failed.push_back(flutter::EncodableValue(*id));
      continue;
    }
    registered_hotkeys_.push_back(static_cast<int>(*id));
  }
  return failed;
}

void FlutterWindow::UnregisterHotkeys() {
  HWND hwnd = GetHandle();
  for (int id : registered_hotkeys_) {
    if (hwnd) {
      UnregisterHotKey(hwnd, id);
    }
  }
  registered_hotkeys_.clear();
}

void FlutterWindow::SetTaskbarStatus(const std::string& status) {
  if (status == taskbar_status_) {
    return;
  }
  taskbar_status_ = status;
  ApplyWindowIcon();
  ApplyTaskbarDot();
}

void FlutterWindow::ApplyWindowIcon() {
  HWND hwnd = GetHandle();
  if (!hwnd) {
    return;
  }
  int resource = IDI_APP_ICON_WINDOW;
  if (taskbar_status_ == "ok") {
    resource = IDI_APP_ICON_CONNECTED;
  } else if (taskbar_status_ == "pending") {
    resource = IDI_APP_ICON_PENDING;
  } else if (taskbar_status_ == "error") {
    resource = IDI_APP_ICON_FAILED;
  }
  const int dpi = static_cast<int>(FlutterDesktopGetDpiForHWND(hwnd));
  const auto apply = [&](WPARAM type, int size, HICON* current) {
    const int pixels = MulDiv(size, dpi, 96);
    auto icon = static_cast<HICON>(LoadImageW(GetModuleHandle(nullptr), MAKEINTRESOURCEW(resource),
                                              IMAGE_ICON, pixels, pixels, LR_DEFAULTCOLOR));
    if (!icon) {
      return;
    }
    SendMessage(hwnd, WM_SETICON, type, reinterpret_cast<LPARAM>(icon));
    ReplaceIcon(current, icon);
  };
  apply(ICON_BIG, 32, &window_icon_big_);
  apply(ICON_SMALL, 16, &window_icon_small_);
}

void FlutterWindow::ApplyTaskbarDot() {
  HWND hwnd = GetHandle();
  if (!hwnd) {
    return;
  }
  const bool head = TaskbarCornerIsOnLogoHead();
  int resource = 0;
  if (taskbar_status_ == "ok") {
    resource = head ? IDI_STATUS_HEAD_CONNECTED : IDI_STATUS_DOT_CONNECTED;
  } else if (taskbar_status_ == "pending") {
    resource = head ? IDI_STATUS_HEAD_PENDING : IDI_STATUS_DOT_PENDING;
  } else if (taskbar_status_ == "error") {
    resource = head ? IDI_STATUS_HEAD_FAILED : IDI_STATUS_DOT_FAILED;
  }
  HICON dot = nullptr;
  if (resource && TaskbarShowsFixedIcon()) {
    const int pixels = MulDiv(16, static_cast<int>(FlutterDesktopGetDpiForHWND(hwnd)), 96);
    dot = static_cast<HICON>(LoadImageW(GetModuleHandle(nullptr), MAKEINTRESOURCEW(resource), IMAGE_ICON,
                                        pixels, pixels, LR_DEFAULTCOLOR));
  }
  // Not kept: quitting ends COM (wWinMain) before this window is gone.
  Microsoft::WRL::ComPtr<ITaskbarList3> taskbar;
  if (SUCCEEDED(CoCreateInstance(CLSID_TaskbarList, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&taskbar))) &&
      SUCCEEDED(taskbar->HrInit())) {
    // Refused while the window has no button; TaskbarButtonCreated then sets it.
    taskbar->SetOverlayIcon(hwnd, dot, nullptr);
  }
  // the taskbar has its own copy
  ReplaceIcon(&dot, nullptr);
}

void FlutterWindow::EndSession(HWND hwnd) {
  if (ending_session_) {
    return;
  }
  ending_session_ = true;
  // Dart stops the connection and the core and removes the tray icon, then quits. Should it not
  // finish in time, the app quits anyway: the core then stops by itself when the app is gone,
  // restoring the system proxy.
  if (session_channel_) {
    session_channel_->InvokeMethod("endSession", nullptr);
  }
  SetTimer(hwnd, kEndSessionTimer, kEndSessionTimeoutMs, nullptr);
}

void FlutterWindow::OnDestroy() {
  SetTaskbarStatus("none");
  UnwatchTaskbarPins(taskbar_pins_watch_);
  taskbar_pins_watch_ = 0;
  UnregisterHotkeys();
  hotkeys_.clear();
  hotkeys_channel_ = nullptr;
  session_channel_ = nullptr;
  opened_files_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Not a case below: the number is known only at run time.
  if (message == TaskbarButtonCreatedMessage()) {
    ApplyTaskbarDot();
  }
  switch (message) {
    case kTaskbarPinsChanged:
      TaskbarPinsMessageReceived(wparam, lparam);
      ApplyTaskbarDot();
      return 0;
    // A setup run while the app is open closes it through the Restart Manager
    // (CloseApplications=force), which sends WM_QUERYENDSESSION and WM_ENDSESSION with
    // ENDSESSION_CLOSEAPP, as Windows does at logoff, and then waits for the app to exit. An app
    // that stays open, hidden in the tray, holds up the setup until the Restart Manager kills it,
    // or makes the user close it by hand (hiddify-app#2573).
    case WM_ENDSESSION:
      if (wparam) {
        EndSession(hwnd);
      }
      return 0;
    // a file opened with the app while it runs, from the copy Explorer started for it
    case WM_COPYDATA:
      if (auto path = OpenedFileFromCopyData(lparam)) {
        AddOpenedFiles({*path});
        if (opened_files_channel_) {
          opened_files_channel_->InvokeMethod("opened", nullptr);
        }
        return TRUE;
      }
      break;
    case WM_TIMER:
      if (wparam == kEndSessionTimer) {
        KillTimer(hwnd, kEndSessionTimer);
        PostQuitMessage(0);
        return 0;
      }
      break;
    // The user switched the keyboard layout: a letter or digit hotkey is registered again for the
    // virtual key the new layout gives the same physical key.
    case WM_INPUTLANGCHANGE:
      if (!hotkeys_.empty()) {
        SetHotkeys(hotkeys_);
      }
      break;
    // The window moved to a screen with another scale: the icon is loaded again for it.
    case WM_DPICHANGED:
      ApplyWindowIcon();
      ApplyTaskbarDot();
      break;
    // A global hotkey Dart registered (SetHotkeys) was pressed, whichever window has the focus.
    case WM_HOTKEY:
      if (hotkeys_channel_) {
        hotkeys_channel_->InvokeMethod(
            "pressed", std::make_unique<flutter::EncodableValue>(static_cast<int32_t>(wparam)));
      }
      return 0;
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
