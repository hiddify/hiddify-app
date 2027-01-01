#ifndef RUNNER_TASKBAR_PIN_H_
#define RUNNER_TASKBAR_PIN_H_

#include <windows.h>

// Whether the app's taskbar button shows an icon that is not the window's, so that the window's icon
// (WM_SETICON) does not reach it: the pinned shortcut's while the app's own button is pinned, the
// package's in the MSIX version.
bool TaskbarShowsFixedIcon();

// Whether the taskbar draws a picture on the button's corner (SetOverlayIcon) where the head of the
// logo's "i" is, so that a head in another color covers it (head in tool/icons/main.go).
bool TaskbarCornerIsOnLogoHead();

// Posts |message| to |hwnd| when a shortcut is pinned to the taskbar or unpinned. Returns the
// registration for UnwatchTaskbarPins, 0 when it failed. Handle the message with
// TaskbarPinsMessageReceived.
ULONG WatchTaskbarPins(HWND hwnd, UINT message);
void UnwatchTaskbarPins(ULONG registration);

// Frees what a |message| of WatchTaskbarPins carries.
void TaskbarPinsMessageReceived(WPARAM wparam, LPARAM lparam);

#endif  // RUNNER_TASKBAR_PIN_H_
