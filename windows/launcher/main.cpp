// The portable zip's Hiddify.exe: starts app\Hiddify.exe beside it and passes its arguments on.
//
// The portable zip unpacks to
//   Hiddify\Hiddify.exe   this launcher
//   Hiddify\app\          the whole release; a new release replaces this folder
//   Hiddify\data\         the settings and profiles, made on the first run (see portableDataPath
//                         in lib/core/directories/directories_provider.dart)
// A shortcut (.lnk) can not do this: it holds an absolute path, which breaks once the folder is
// unpacked elsewhere or moved.
#include <windows.h>
#include <shellapi.h>

#include <string>

namespace {

std::wstring ModulePath() {
  std::wstring path(MAX_PATH, L'\0');
  for (;;) {
    const DWORD size = static_cast<DWORD>(path.size());
    const DWORD length = GetModuleFileNameW(nullptr, path.data(), size);
    if (length == 0) return L"";
    if (length < size) {
      path.resize(length);
      return path;
    }
    path.resize(path.size() * 2);
  }
}

// The command line without the program name, quoted or not.
const wchar_t* Arguments() {
  const wchar_t* line = GetCommandLineW();
  if (*line == L'"') {
    ++line;
    while (*line && *line != L'"') ++line;
    if (*line) ++line;
  } else {
    while (*line && *line != L' ' && *line != L'\t') ++line;
  }
  while (*line == L' ' || *line == L'\t') ++line;
  return line;
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE, _In_opt_ HINSTANCE, _In_ wchar_t*, _In_ int show) {
  const std::wstring self = ModulePath();
  const std::wstring root = self.substr(0, self.find_last_of(L'\\'));
  const std::wstring app_dir = root + L"\\app";
  const std::wstring app = app_dir + L"\\Hiddify.exe";

  // ShellExecuteEx rather than CreateProcess, so a UAC prompt is shown if the app ever asks for one.
  SHELLEXECUTEINFOW info = {};
  info.cbSize = sizeof(info);
  info.fMask = SEE_MASK_NOASYNC | SEE_MASK_FLAG_NO_UI;
  info.lpFile = app.c_str();
  info.lpParameters = Arguments();
  info.lpDirectory = app_dir.c_str();
  info.nShow = show;
  if (ShellExecuteExW(&info)) return 0;

  const DWORD error = GetLastError();
  if (error == ERROR_CANCELLED) return 1;  // the UAC prompt was refused
  const std::wstring message = L"Hiddify could not be started:\n" + app +
                               L"\n\nKeep this file next to the \"app\" folder from the same zip.";
  MessageBoxW(nullptr, message.c_str(), L"Hiddify", MB_OK | MB_ICONERROR);
  return 1;
}
