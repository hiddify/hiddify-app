import 'dart:typed_data';

import 'package:hiddify/features/qr_image/data/linux_screen_capture.dart';
import 'package:hiddify/features/qr_image/data/macos_screen_capture.dart'
    if (dart.library.js_interop) 'package:hiddify/features/qr_image/data/screen_capture_web.dart';
import 'package:hiddify/features/qr_image/data/windows_screen_capture.dart'
    if (dart.library.js_interop) 'package:hiddify/features/qr_image/data/screen_capture_web.dart';
import 'package:hiddify/utils/platform_utils.dart';

/// What the system's screenshot tool gave back.
sealed class ScreenCaptureResult {
  const ScreenCaptureResult();
}

/// The picked area, as an encoded image (PNG, BMP…).
final class ScreenCaptured extends ScreenCaptureResult {
  const ScreenCaptured(this.image);
  final Uint8List image;
}

final class ScreenCaptureCancelled extends ScreenCaptureResult {
  const ScreenCaptureCancelled();
}

/// The tool failed; [reason] is for the log.
final class ScreenCaptureFailed extends ScreenCaptureResult {
  const ScreenCaptureFailed(this.reason);
  final String reason;
}

/// The system has no way to give the app the screen (a Linux desktop with no Screenshot portal, on
/// Wayland); [reason] is for the log. The user is told to save the code as an image instead.
final class ScreenCaptureUnsupported extends ScreenCaptureResult {
  const ScreenCaptureUnsupported(this.reason);
  final String reason;
}

/// The system's own ways to get an image: its tool for picking part of the screen, and its clipboard.
///
/// A new platform is one more subclass in [ScreenCapture.forPlatform].
abstract class ScreenCapture {
  const ScreenCapture();

  /// The capture for this platform, or null where there is none.
  static ScreenCapture? forPlatform() {
    if (PlatformUtils.isWindows) return const WindowsScreenCapture();
    if (PlatformUtils.isMacOS) return const MacosScreenCapture();
    if (PlatformUtils.isLinux) return const LinuxScreenCapture();
    return null;
  }

  /// Whether the system lets the app capture the screen.
  bool get hasPermission => true;

  /// Shows the system's own permission request. Systems show it once; after a denial the
  /// permission is turned on in the system settings ([openPermissionSettings]).
  void requestPermission() {}

  /// Opens the system settings page that holds the permission.
  Future<void> openPermissionSettings() async {}

  /// Opens the screenshot tool and waits for the user to pick an area.
  Future<ScreenCaptureResult> capture();

  /// The image on the clipboard, encoded (PNG, BMP…), or null when it holds none.
  Future<Uint8List?> clipboardImage();
}
