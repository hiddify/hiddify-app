#include "opened_files.h"

#include <shellapi.h>

#include <algorithm>
#include <cwctype>
#include <mutex>

#include "utils.h"

namespace {

constexpr wchar_t kWindowClass[] = L"FLUTTER_RUNNER_WIN32_WINDOW";
constexpr wchar_t kWindowTitle[] = L"Hiddify";
// A copy that started a moment before has the mutex but no window yet.
constexpr int kWaitForWindowMs = 10000;

std::mutex pending_mutex;
std::vector<std::wstring> pending;

bool IsProfileFile(const std::wstring& path) {
  const auto dot = path.find_last_of(L'.');
  if (dot == std::wstring::npos) {
    return false;
  }
  std::wstring ext = path.substr(dot);
  std::transform(ext.begin(), ext.end(), ext.begin(),
                 [](wchar_t c) { return static_cast<wchar_t>(std::towlower(c)); });
  if (ext != L".ovpn" && ext != L".conf" && ext != L".zip") {
    return false;
  }
  const DWORD attributes = ::GetFileAttributesW(path.c_str());
  return attributes != INVALID_FILE_ATTRIBUTES &&
         (attributes & FILE_ATTRIBUTE_DIRECTORY) == 0;
}

HWND FindAppWindow() {
  HWND hwnd = ::FindWindow(kWindowClass, kWindowTitle);
  if (hwnd) {
    return hwnd;
  }
  for (int waited = 0; waited < kWaitForWindowMs && !hwnd; waited += 100) {
    // looked for each time: that copy may be quitting
    HANDLE running = ::OpenMutexW(SYNCHRONIZE, FALSE, L"HiddifyMutex");
    if (!running) {
      return nullptr;
    }
    ::CloseHandle(running);
    ::Sleep(100);
    hwnd = ::FindWindow(kWindowClass, kWindowTitle);
  }
  return hwnd;
}

}  // namespace

std::vector<std::wstring> OpenedFilesFromCommandLine() {
  std::vector<std::wstring> paths;
  int argc;
  wchar_t** argv = ::CommandLineToArgvW(::GetCommandLineW(), &argc);
  if (argv == nullptr) {
    return paths;
  }
  for (int i = 1; i < argc; i++) {
    std::wstring arg(argv[i]);
    if (IsProfileFile(arg)) {
      paths.push_back(arg);
    }
  }
  ::LocalFree(argv);
  return paths;
}

bool SendOpenedFilesToInstance(const std::vector<std::wstring>& paths) {
  HWND hwnd = FindAppWindow();
  if (!hwnd) {
    return false;
  }
  // the running app may now set the foreground window: it shows the confirmation
  DWORD process_id = 0;
  ::GetWindowThreadProcessId(hwnd, &process_id);
  ::AllowSetForegroundWindow(process_id);
  for (const auto& path : paths) {
    COPYDATASTRUCT cds;
    cds.dwData = kOpenedFileMessageId;
    cds.cbData = static_cast<DWORD>((path.size() + 1) * sizeof(wchar_t));
    cds.lpData = const_cast<wchar_t*>(path.c_str());
    ::SendMessageTimeout(hwnd, WM_COPYDATA, 0, reinterpret_cast<LPARAM>(&cds),
                         SMTO_ABORTIFHUNG, 5000, nullptr);
  }
  // the app may be hidden in the tray
  WINDOWPLACEMENT place = {sizeof(WINDOWPLACEMENT)};
  ::GetWindowPlacement(hwnd, &place);
  ::ShowWindow(hwnd, place.showCmd == SW_SHOWMAXIMIZED ? SW_SHOWMAXIMIZED : SW_RESTORE);
  ::SetForegroundWindow(hwnd);
  return true;
}

std::optional<std::wstring> OpenedFileFromCopyData(LPARAM lparam) {
  const auto* cds = reinterpret_cast<const COPYDATASTRUCT*>(lparam);
  if (cds == nullptr || cds->dwData != kOpenedFileMessageId || cds->lpData == nullptr ||
      cds->cbData < sizeof(wchar_t)) {
    return std::nullopt;
  }
  // the sender is any program: the length is the data's, not up to a terminator it may lack
  const auto* chars = static_cast<const wchar_t*>(cds->lpData);
  std::wstring path(chars, cds->cbData / sizeof(wchar_t));
  path.erase(std::find(path.begin(), path.end(), L'\0'), path.end());
  // only a profile file that exists, as from the command line
  if (!IsProfileFile(path)) {
    return std::nullopt;
  }
  return path;
}

void AddOpenedFiles(const std::vector<std::wstring>& paths) {
  std::lock_guard<std::mutex> lock(pending_mutex);
  pending.insert(pending.end(), paths.begin(), paths.end());
}

std::vector<std::string> TakeOpenedFiles() {
  std::lock_guard<std::mutex> lock(pending_mutex);
  std::vector<std::string> paths;
  for (const auto& path : pending) {
    paths.push_back(Utf8FromUtf16(path.c_str()));
  }
  pending.clear();
  return paths;
}
