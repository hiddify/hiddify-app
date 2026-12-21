import 'dart:typed_data';

import 'package:hiddify/features/qr_image/data/screen_capture.dart';

// The web build's stand-ins for the desktop captures, which use FFI (win32, CoreGraphics): never
// chosen there, since the browser is none of those systems to [ScreenCapture.forPlatform].

class WindowsScreenCapture extends _NoCapture {
  const WindowsScreenCapture();
}

class MacosScreenCapture extends _NoCapture {
  const MacosScreenCapture();
}

abstract class _NoCapture extends ScreenCapture {
  const _NoCapture();

  @override
  Future<ScreenCaptureResult> capture() async => const ScreenCaptureUnsupported('web');

  @override
  Future<Uint8List?> clipboardImage() async => null;
}
