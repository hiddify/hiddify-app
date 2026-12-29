#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"
#include "opened_files.h"
#include "app_links/app_links_plugin_c_api.h"
// #include <protocol_handler_windows/protocol_handler_windows_plugin_c_api.h>

bool SendAppLinkToInstance(const std::wstring &title)
{
  // Find our exact window
  HWND hwnd = ::FindWindow(L"FLUTTER_RUNNER_WIN32_WINDOW", title.c_str());

  if (hwnd)
  {
    // Dispatch new link to current window
    SendAppLink(hwnd);

    // (Optional) Restore our window to front in same state
    WINDOWPLACEMENT place = {sizeof(WINDOWPLACEMENT)};
    GetWindowPlacement(hwnd, &place);

    switch (place.showCmd)
    {
    case SW_SHOWMAXIMIZED:
      ShowWindow(hwnd, SW_SHOWMAXIMIZED);
      break;
    case SW_SHOWMINIMIZED:
      ShowWindow(hwnd, SW_RESTORE);
      break;
    default:
      ShowWindow(hwnd, SW_NORMAL);
      break;
    }

    SetWindowPos(0, HWND_TOP, 0, 0, 0, 0, SWP_SHOWWINDOW | SWP_NOSIZE | SWP_NOMOVE);
    SetForegroundWindow(hwnd);
    // END (Optional) Restore

    // Window has been found, don't create another one.
    return true;
  }

  return false;
}

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command)
{

  // A launch at login (the Run key, the Startup folder shortcut or the MSIX startup task) can
  // find a copy that another of those entries already started. Showing that copy's window, as a
  // second launch by hand does, would undo a silent start, so this one just leaves.
  const bool autostart = wcsstr(command_line, L"--autostart") != nullptr;
  if (autostart && ::FindWindow(L"FLUTTER_RUNNER_WIN32_WINDOW", L"Hiddify") != nullptr)
  {
    return EXIT_SUCCESS;
  }

  // A .ovpn, .conf or .zip file opened with the app goes to the copy that runs, which asks the
  // user before adding it; with none running, this copy starts and keeps it for Dart to take.
  const auto opened_files = OpenedFilesFromCommandLine();
  if (!opened_files.empty())
  {
    if (SendOpenedFilesToInstance(opened_files))
    {
      return EXIT_SUCCESS;
    }
    AddOpenedFiles(opened_files);
  }

  // Replace "example" with the generated title found as parameter of `window.Create` in this file.
  // You may ignore the result if you need to create another window.
  if (SendAppLinkToInstance(L"Hiddify"))
  {
    return EXIT_SUCCESS;
  }

  HANDLE hMutexInstance = CreateMutex(NULL, TRUE, L"HiddifyMutex");
  // read at once: any call after it may set another one
  bool other_copy = GetLastError() == ERROR_ALREADY_EXISTS;
  HWND handle = FindWindowA(NULL, "Hiddify");

  // Another copy without a window of that title starts, and will have one, or quits: its window is gone at
  // once, the process a few seconds later (WindowNotifier.exit). Once it has ended, this copy takes its place.
  for (int waited = 0; other_copy && handle == NULL && waited < 20000; waited += 100)
  {
    const DWORD taken = ::WaitForSingleObject(hMutexInstance, 100);
    if (taken == WAIT_OBJECT_0 || taken == WAIT_ABANDONED)
    {
      other_copy = false;
      break;
    }
    handle = FindWindowA(NULL, "Hiddify");
  }

  // as above, for two of those entries at once: the other copy had no window yet when it was looked for
  if (other_copy && autostart)
  {
    return EXIT_SUCCESS;
  }

  if (other_copy)
  {
    // Another copy took the mutex after this one looked for it (Explorer starts one copy per
    // file at once): hand the files to it, waiting for its window, or they are lost.
    if (!opened_files.empty() && SendOpenedFilesToInstance(opened_files))
    {
      return EXIT_SUCCESS;
    }
    // Explicit paths instead of DartProject(L"data"): the ICU table ships as
  // data\icudtl.bin (not .dat), because antivirus sandboxes feed every *.dat in
  // an archive to rundll32 and trip "DLL with spoofed extension" rules.
  flutter::DartProject project(L"data\\flutter_assets", L"data\\icudtl.bin",
                               L"data\\app.so");
    std::vector<std::string> command_line_arguments = GetCommandLineArguments();
    project.set_dart_entrypoint_arguments(std::move(command_line_arguments));
    FlutterWindow window(project);
    if (window.SendAppLinkToInstance(L"Hiddify"))
    {
      return false;
    }

    WINDOWPLACEMENT place = {sizeof(WINDOWPLACEMENT)};
    GetWindowPlacement(handle, &place);
    ShowWindow(handle, SW_NORMAL);
    return 0;
  }

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent())
  {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  // Explicit paths instead of DartProject(L"data"): the ICU table ships as
  // data\icudtl.bin (not .dat), because antivirus sandboxes feed every *.dat in
  // an archive to rundll32 and trip "DLL with spoofed extension" rules.
  flutter::DartProject project(L"data\\flutter_assets", L"data\\icudtl.bin",
                               L"data\\app.so");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"Hiddify", origin, size))
  {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0))
  {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  ReleaseMutex(hMutexInstance);
  return EXIT_SUCCESS;
}
