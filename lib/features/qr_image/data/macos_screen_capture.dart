import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:hiddify/features/qr_image/data/screen_capture.dart';
import 'package:url_launcher/url_launcher.dart';

/// macOS: `screencapture -i`, the same picker as Cmd+Shift+4. It returns when the user is done, and
/// writes no file on a cancel. Without the Screen Recording permission it captures nothing at all.
class MacosScreenCapture extends ScreenCapture {
  const MacosScreenCapture();

  static final _coreGraphics = DynamicLibrary.open('/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics');
  static final _preflight = _coreGraphics.lookupFunction<Bool Function(), bool Function()>(
    'CGPreflightScreenCaptureAccess',
  );
  static final _request = _coreGraphics.lookupFunction<Bool Function(), bool Function()>(
    'CGRequestScreenCaptureAccess',
  );

  @override
  bool get hasPermission => _preflight();

  /// Shows macOS's prompt the first time; it doesn't wait for the answer.
  @override
  void requestPermission() => _request();

  @override
  Future<void> openPermissionSettings() async {
    await launchUrl(Uri.parse('x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture'));
  }

  /// AppleScript gives the clipboard's PNG as `«data PNGf89504E47…»`, and an error when it holds none.
  @override
  Future<Uint8List?> clipboardImage() async {
    const prefix = '«data PNGf';
    final run = await Process.run('/usr/bin/osascript', ['-e', 'the clipboard as «class PNGf»']);
    final out = '${run.stdout}'.trim();
    if (run.exitCode != 0 || !out.startsWith(prefix) || !out.endsWith('»')) return null;
    final hex = out.substring(prefix.length, out.length - 1);
    final png = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < png.length; i++) {
      png[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return png;
  }

  @override
  Future<ScreenCaptureResult> capture() async {
    final dir = await Directory.systemTemp.createTemp('hiddify-screen-qr');
    final file = File('${dir.path}/capture.png');
    try {
      final run = await Process.run('/usr/sbin/screencapture', ['-i', '-x', '-t', 'png', file.path]);
      if (await file.exists() && await file.length() > 0) return ScreenCaptured(await file.readAsBytes());
      // a cancel (Esc) and a refused capture both exit with 1; only a refusal prints an error,
      // e.g. "could not create image from rect" without the Screen Recording permission
      final error = '${run.stderr}'.trim();
      if (error.isEmpty) return const ScreenCaptureCancelled();
      return ScreenCaptureFailed('screencapture: $error (exit code ${run.exitCode})');
    } on ProcessException catch (e) {
      return ScreenCaptureFailed('screencapture could not run: ${e.message}');
    } finally {
      await dir.delete(recursive: true).catchError((_) => dir);
    }
  }
}
