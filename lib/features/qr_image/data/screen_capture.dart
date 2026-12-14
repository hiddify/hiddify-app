import 'dart:io';
import 'dart:typed_data';

import 'package:hiddify/features/screen_qr/data/linux_screen_capture.dart';
import 'package:hiddify/features/screen_qr/data/macos_screen_capture.dart';
import 'package:hiddify/features/screen_qr/data/windows_screen_capture.dart';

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

/// Opens the system's own tool for picking part of the screen, and waits for the user to pick one.
///
/// A new platform is one more subclass in [ScreenCapture.forPlatform].
abstract class ScreenCapture {
  const ScreenCapture();

  /// The capture for this platform, or null where there is none.
  static ScreenCapture? forPlatform() {
    if (Platform.isWindows) return const WindowsScreenCapture();
    if (Platform.isMacOS) return const MacosScreenCapture();
    if (Platform.isLinux) return const LinuxScreenCapture();
    return null;
  }

  /// Whether the system lets the app capture the screen.
  bool get hasPermission => true;

  /// Shows the system's own permission request. Systems show it once; after a denial the
  /// permission is turned on in the system settings ([openPermissionSettings]).
  void requestPermission() {}

  /// Opens the system settings page that holds the permission.
  Future<void> openPermissionSettings() async {}

  Future<ScreenCaptureResult> capture();
}
