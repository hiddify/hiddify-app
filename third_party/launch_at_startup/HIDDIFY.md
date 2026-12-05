# launch_at_startup 0.5.1, patched

A copy of [launch_at_startup 0.5.1](https://pub.dev/packages/launch_at_startup/versions/0.5.1)
(MIT, see LICENSE) with one change: `lib/src/app_auto_launcher_impl_windows.dart` uses
win32_registry 3 instead of 2, closes the keys it opens and creates them when missing. It reads and writes the same
values as before, so autostart entries made by earlier versions of the app keep working.

0.5.1 pins win32_registry 2, and so win32 5, while the Android plugins that support AGP's
built-in Kotlin (share_plus 13.2+, package_info_plus 10.2+) need win32 6. Release 0.6.0
moves every platform onto a new native library (macOS 13+ at runtime for SMAppService, MSIX
through a COM shortcut), a behavior change this app does not take as a side effect.

Remove this directory and the `dependency_overrides` entry in `pubspec.yaml` once the app moves
to launch_at_startup 0.6 or later.
