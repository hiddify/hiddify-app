#ifndef RUNNER_OPENED_FILES_H_
#define RUNNER_OPENED_FILES_H_

#include <windows.h>

#include <optional>
#include <string>
#include <vector>

// Files the system opens with the app: a double click on a .ovpn file, "Open with" on a .conf
// or .zip (the keys are written by windows/packaging/exe/inno_setup.sas and the MSIX manifest).
// Explorer starts one Hiddify.exe per file with its path; a copy that finds the app running
// hands the path to it and leaves. The app keeps the paths until Dart takes them over the
// com.hiddify.app/opened_files channel (lib/features/profile/add/opened_files.dart).

// WM_COPYDATA's dwData for a path, so app_links' own WM_COPYDATA is told apart: "HFOP".
constexpr ULONG_PTR kOpenedFileMessageId = 0x48464F50;

// The arguments that are profile files that exist (.ovpn, .conf, .zip).
std::vector<std::wstring> OpenedFilesFromCommandLine();

// Hands |paths| to the running app, waiting a little for its window when another copy is
// still starting. False when no copy runs: this one then keeps them itself.
bool SendOpenedFilesToInstance(const std::vector<std::wstring>& paths);

// The path a WM_COPYDATA with kOpenedFileMessageId carries.
std::optional<std::wstring> OpenedFileFromCopyData(LPARAM lparam);

void AddOpenedFiles(const std::vector<std::wstring>& paths);

// The paths kept so far, in UTF-8; the list is empty after.
std::vector<std::string> TakeOpenedFiles();

#endif  // RUNNER_OPENED_FILES_H_
