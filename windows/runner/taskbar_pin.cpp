#include "taskbar_pin.h"

#include <appmodel.h>
#include <knownfolders.h>
#include <propsys.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <wrl/client.h>

#include <string>

using Microsoft::WRL::ComPtr;

namespace {

// Where Windows keeps one shortcut for each program pinned to the taskbar; empty when unknown.
std::wstring PinsFolder() {
  PWSTR user_pinned = nullptr;
  std::wstring folder;
  if (SUCCEEDED(::SHGetKnownFolderPath(FOLDERID_UserPinned, KF_FLAG_DEFAULT, nullptr, &user_pinned))) {
    folder = std::wstring(user_pinned) + L"\\TaskBar";
  }
  ::CoTaskMemFree(user_pinned);
  return folder;
}

// The taskbar identity |shortcut| carries; empty when it has none.
std::wstring ShortcutIdentity(const std::wstring& shortcut) {
  // PKEY_AppUserModel_ID
  static constexpr PROPERTYKEY kIdentity = {
      {0x9F4C2855, 0x9F79, 0x4B39, {0xA8, 0xD0, 0xE1, 0xD4, 0x2D, 0xE1, 0xD5, 0xF3}}, 5};
  ComPtr<IPersistFile> file;
  ComPtr<IPropertyStore> properties;
  if (FAILED(::CoCreateInstance(CLSID_ShellLink, nullptr, CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&file))) ||
      FAILED(file->Load(shortcut.c_str(), STGM_READ | STGM_SHARE_DENY_NONE)) || FAILED(file.As(&properties))) {
    return L"";
  }
  PROPVARIANT value = {};
  std::wstring identity;
  if (SUCCEEDED(properties->GetValue(kIdentity, &value)) && value.vt == VT_LPWSTR && value.pwszVal) {
    identity = value.pwszVal;
  }
  ::PropVariantClear(&value);
  return identity;
}

// Whether a pinned shortcut has this app's taskbar identity (SetTaskbarIdentity in main.cpp), as the one
// Windows makes when the user pins the running app's button. Only such a shortcut shares its button, and
// so its icon, with the window: beside any other one, as a pinned Start menu shortcut, the window has a
// button of its own with its own icon.
bool IsPinned() {
  PWSTR own = nullptr;
  std::wstring identity;
  if (SUCCEEDED(::GetCurrentProcessExplicitAppUserModelID(&own)) && own) {
    identity = own;
  }
  ::CoTaskMemFree(own);
  const std::wstring folder = PinsFolder();
  if (folder.empty() || identity.empty()) {
    return false;
  }
  WIN32_FIND_DATAW found;
  HANDLE search = ::FindFirstFileW((folder + L"\\*.lnk").c_str(), &found);
  if (search == INVALID_HANDLE_VALUE) {
    return false;
  }
  bool pinned = false;
  do {
    const std::wstring other = ShortcutIdentity(folder + L"\\" + found.cFileName);
    pinned = ::CompareStringOrdinal(other.c_str(), -1, identity.c_str(), -1, TRUE) == CSTR_EQUAL;
  } while (!pinned && ::FindNextFileW(search, &found));
  ::FindClose(search);
  return pinned;
}

bool IsPackaged() {
  UINT32 length = 0;
  return ::GetCurrentPackageFullName(&length, nullptr) != APPMODEL_ERROR_NO_PACKAGE;
}

}  // namespace

bool TaskbarShowsFixedIcon() {
  static const bool packaged = IsPackaged();
  return packaged || IsPinned();
}

bool TaskbarCornerIsOnLogoHead() {
  // Windows 10 draws it at the bottom of the icon.
  static const bool windows11 = [] {
    OSVERSIONINFOEXW version = {};
    version.dwOSVersionInfoSize = sizeof(version);
    version.dwBuildNumber = 22000;
    return ::VerifyVersionInfoW(&version, VER_BUILDNUMBER,
                                ::VerSetConditionMask(0, VER_BUILDNUMBER, VER_GREATER_EQUAL)) != FALSE;
  }();
  // A right to left Windows mirrors the taskbar, and a package's icon has its own margins.
  static const bool right_to_left = [] {
    DWORD layout = 0;
    ::GetLocaleInfoW(MAKELCID(::GetUserDefaultUILanguage(), SORT_DEFAULT),
                     LOCALE_IREADINGLAYOUT | LOCALE_RETURN_NUMBER, reinterpret_cast<LPWSTR>(&layout),
                     sizeof(layout) / sizeof(wchar_t));
    return layout == 1;
  }();
  return windows11 && !right_to_left && !IsPackaged();
}

ULONG WatchTaskbarPins(HWND hwnd, UINT message) {
  const std::wstring folder = PinsFolder();
  PIDLIST_ABSOLUTE item = folder.empty() ? nullptr : ::ILCreateFromPathW(folder.c_str());
  if (!item) {
    return 0;
  }
  SHChangeNotifyEntry entry = {};
  entry.pidl = item;
  entry.fRecursive = FALSE;
  const ULONG registration = ::SHChangeNotifyRegister(
      hwnd, SHCNRF_InterruptLevel | SHCNRF_ShellLevel | SHCNRF_NewDelivery,
      SHCNE_CREATE | SHCNE_DELETE | SHCNE_RENAMEITEM | SHCNE_UPDATEITEM | SHCNE_UPDATEDIR, message, 1, &entry);
  ::ILFree(item);
  return registration;
}

void UnwatchTaskbarPins(ULONG registration) {
  if (registration) {
    ::SHChangeNotifyDeregister(registration);
  }
}

void TaskbarPinsMessageReceived(WPARAM wparam, LPARAM lparam) {
  PIDLIST_ABSOLUTE* items = nullptr;
  LONG event = 0;
  HANDLE lock = ::SHChangeNotification_Lock(reinterpret_cast<HANDLE>(wparam), static_cast<DWORD>(lparam),
                                            &items, &event);
  if (lock) {
    ::SHChangeNotification_Unlock(lock);
  }
}
