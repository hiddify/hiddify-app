# Global hotkeys

Two keyboard shortcuts that work from any app, even with the window hidden in the tray (Windows,
macOS, Linux on X11): one connects or disconnects, the other switches to the next service mode.
Both are off until the user sets them in Settings > General > Keyboard shortcuts.

## What it does

- **Connect or disconnect**: what the tray's item does (`toggleConnectionFromDesktop`). With the
  kill switch's hold to stop, a disconnect is refused: the window is shown with the hint.
- **Switch to the next service mode**: the next of `ServiceMode.choices` after the current one
  (`cycleServiceModeFromDesktop`). The kill switch keeps VPN mode, so with it on the hotkey only
  goes between VPN and router mode where both are offered. A running connection follows the new
  mode, as when it is picked in the app.
- A hotkey is at least one modifier (Ctrl, Alt, Shift, and the Windows key, Command or Super)
  and one key among A–Z, 0–9, F1–F12 and Space. The letters are the keys where they are on a US
  keyboard, whatever the layout, so a hotkey set under the Persian layout still works under the
  English one.
- A hotkey that could not be registered is shown in red under its tile: another app holds the
  combination, both actions have the same one, or the desktop has no global hotkeys (Wayland).

## How it works

1. The user taps a tile; `GlobalHotkeysNotifier.pauseForRecording` unregisters every hotkey, so
   one already set reaches the dialog instead of running its action. The dialog
   (`_RecordHotkeyDialog`) reads the next key pressed (`event.physicalKey`, `Hotkey.keyOf`) and the
   modifiers held (`HardwareKeyboard`). Esc or Cancel keep the old hotkey, Clear turns it off; a
   key without a modifier, a key not offered, or the other action's hotkey is refused with a
   message. `resumeAfterRecording` registers the hotkeys again.
2. The hotkey is saved as a compact string, `ctrl+alt+H` (`Hotkey.toJson`; modifiers in a fixed
   order, then the key), in `hotkey_toggle_connection` or `hotkey_cycle_service_mode`
   (`HotkeyPreferences`); "" is off. A saved value that no longer parses reads as off.
3. `GlobalHotkeysNotifier` (keepAlive, started in `lib/bootstrap.dart` on desktop) listens to both
   preferences. On each change it sends all the hotkeys at once with `setHotkeys` on channel
   `com.hiddify.app/hotkeys` (`MethodHotkeysChannel`): a list of `{id, key, modifiers}`, the id
   being `HotkeyAction.id` (1 connect or disconnect, 2 next service mode). The native side drops
   every previous registration and answers the ids it could not register; the notifier's state is
   those actions, which the tiles show. One registration runs at a time; a change that comes while
   one runs is sent right after it.
4. A press comes back as `pressed` with the id. The notifier runs the action through
   `HotkeyActions.run` (`desktop_actions.dart`), one after the other in the order pressed; a
   refusal is logged.

### Native side

| Platform | File | How |
|---|---|---|
| Windows | `windows/runner/flutter_window.cpp` (`RegisterHotkeysChannel`, `SetHotkeys`, `WM_HOTKEY`) | `RegisterHotKey` on the Flutter window with `MOD_NOREPEAT`; a letter or digit is the key at its US place: its US scan code, turned into the virtual key the active layout gives it (`MapVirtualKeyExW`), so AZERTY or QWERTZ take the key the user pressed; fails when another app holds the combination |
| macOS | `macos/Runner/GlobalHotkeys.swift`, created in `MainFlutterWindow.swift` | Carbon `RegisterEventHotKey` with `kEventHotKeyExclusive` and an `InstallEventHandler` for `kEventHotKeyPressed`; no accessibility permission, works in the App Store sandbox |
| Linux | `linux/global_hotkeys.cc`, created in `my_application.cc` | X11 only: `XGrabKey` on the root window, a letter or digit by its place (its evdev code + 8, not its key symbol, which follows the layout), four times (with and without Caps Lock and Num Lock), and a GDK filter on the root window for `KeyPress`; a grab another client holds is caught with `gdk_x11_display_error_trap_push`/`pop` (BadAccess) |

## Files

- `lib/features/hotkeys/model/hotkey.dart`: `Hotkey` (parse, format, the keys, the physical key
  map), `HotkeyModifier`.
- `lib/features/hotkeys/data/hotkey_preferences.dart`: `HotkeyAction` (ids, preference keys),
  `HotkeyPreferences`.
- `lib/features/hotkeys/data/hotkeys_channel.dart`: `HotkeysChannel`, `MethodHotkeysChannel`.
- `lib/features/hotkeys/notifier/global_hotkeys_notifier.dart`: `GlobalHotkeysNotifier`,
  `HotkeyActions`.
- `lib/features/hotkeys/widget/hotkeys_section.dart`: the tiles and the recording dialog, shown at
  the end of `GeneralPage` on desktop.
- The native files above; `linux/CMakeLists.txt` links libX11.
- Tests: `test/features/hotkeys/`.

## Rules and pitfalls

- The channel name, the method names, the ids and the key and modifier names are shared with the
  three native sides; change them everywhere at once. A key added to `Hotkey.keys` needs an entry in
  each native table, or it is reported as not registered.
- **Wayland**: an app can not grab keys there, so on a Wayland session every hotkey is reported as
  not registered. Bind `HiddifyCli app toggle` (or `HiddifyCli app mode vpn`, …) to a shortcut in
  the desktop's own keyboard settings instead ([desktop-control.md](desktop-control.md)). A GTK app
  forced onto XWayland (`GDK_BACKEND=x11`) grabs only while an X11 window has the focus.
- macOS reports a combination already taken only when the other app registered it the same way
  (Carbon, exclusive); a shortcut the system or another app catches earlier just never reaches
  Hiddify. Windows refuses combinations the system keeps (Win+L and others).
- On Linux the key is looked up once, when grabbed (`XKeysymToKeycode`): a keyboard whose mapping
  changes later keeps the old key until the hotkeys are set again (the next start).
- Super is `Mod4Mask` on Linux, as on most setups; a keyboard map that puts Super elsewhere does not
  match.
- While a hotkey is recorded none is registered, and a press is ignored: the dialog must call
  `resumeAfterRecording`, which the tile does in a `finally`.
- The actions are those of the tray (`desktop_actions.dart`): a hotkey must never connect or change
  the mode in a way the app's own buttons would not, such as around the kill switch.
