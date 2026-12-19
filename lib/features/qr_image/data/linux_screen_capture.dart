import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart';
import 'package:hiddify/features/qr_image/data/screen_capture.dart';

/// Linux: the Screenshot portal (org.freedesktop.portal.Screenshot) with `interactive`, which works
/// on Wayland and X11 where a portal backend runs. The desktop shows its own picker; the portal
/// answers with the file, or with a cancel. Where it cannot (Xfce, MATE and window managers with no
/// portal backend for screenshots), the whole screen, which X11 gives the app itself; on Wayland
/// without the portal nothing can, and the result says so.
class LinuxScreenCapture extends ScreenCapture {
  const LinuxScreenCapture();

  static const _bus = 'org.freedesktop.portal.Desktop';
  static const _screenshot = 'org.freedesktop.portal.Screenshot';

  /// GTK's clipboard, in linux/my_application.cc: Flutter's Clipboard reads text only.
  static const _clipboard = MethodChannel('hiddify/clipboard');

  @override
  Future<Uint8List?> clipboardImage() => _clipboard.invokeMethod<Uint8List>('image');

  @override
  Future<ScreenCaptureResult> capture() async {
    final ScreenCaptureResult portal;
    try {
      portal = await _portal();
    } catch (e) {
      return _wholeScreen('no Screenshot portal: $e');
    }
    if (portal case ScreenCaptureFailed(:final reason)) return _wholeScreen(reason);
    return portal;
  }

  /// The whole screen, from linux/my_application.cc, after the portal failed for [reason].
  Future<ScreenCaptureResult> _wholeScreen(String reason) async {
    final image = await _clipboard.invokeMethod<Uint8List>('screen');
    if (image == null) return ScreenCaptureUnsupported('$reason; and not X11, where the app reads the screen itself');
    return ScreenCaptured(image);
  }

  Future<ScreenCaptureResult> _portal() async {
    final client = DBusClient.session();
    StreamSubscription<DBusSignal>? listening;
    try {
      final portal = DBusRemoteObject(client, name: _bus, path: DBusObjectPath('/org/freedesktop/portal/desktop'));
      // also connects, which gives the client the name the request path is made of
      final version = (await portal.getProperty(_screenshot, 'version', signature: DBusSignature('u'))).asUint32();
      final token = 'hiddify${Random().nextInt(1 << 31)}';
      final sender = client.uniqueName.substring(1).replaceAll('.', '_');
      // The request is where the answer comes from. Portals since 0.9 put it at this path, made
      // from the token; older ones choose their own and only the call's reply names it.
      DBusObjectPath? request = DBusObjectPath('/org/freedesktop/portal/desktop/request/$sender/$token');
      final early = <DBusObjectPath, DBusSignal>{};
      final answer = Completer<DBusSignal>();
      // listen before calling, or a fast answer is missed: every request of this client, kept by
      // path until the reply says which one is ours
      listening = DBusSignalStream(
        client,
        sender: _bus,
        interface: 'org.freedesktop.portal.Request',
        name: 'Response',
        pathNamespace: DBusObjectPath('/org/freedesktop/portal/desktop/request/$sender'),
        signature: DBusSignature('ua{sv}'),
      ).listen((signal) {
        early[signal.path] = signal;
        if (signal.path == request && !answer.isCompleted) answer.complete(signal);
      }, onError: (Object _) {});
      final reply = await portal.callMethod(_screenshot, 'Screenshot', [
        const DBusString(''),
        DBusDict.stringVariant({'handle_token': DBusString(token), 'interactive': const DBusBoolean(true)}),
      ], replySignature: DBusSignature('o'));
      request = reply.values[0].asObjectPath();
      final known = early[request];
      if (known != null && !answer.isCompleted) answer.complete(known);
      final signal = await answer.future.timeout(const Duration(minutes: 5));
      final code = signal.values[0].asUint32();
      if (code == 1) return const ScreenCaptureCancelled();
      if (code != 0) return ScreenCaptureFailed('the Screenshot portal (version $version) answered $code');
      final results = signal.values[1].asStringVariantDict();
      final uri = results['uri']?.asString();
      if (uri == null) return const ScreenCaptureFailed('the Screenshot portal answered without a file');
      return ScreenCaptured(await takeScreenshotFile(File(Uri.parse(uri).toFilePath())));
    } on TimeoutException {
      return const ScreenCaptureCancelled();
    } on DBusMethodResponseException catch (e) {
      return ScreenCaptureFailed('the Screenshot portal: ${e.errorName} ${e.response.values}');
    } finally {
      await listening?.cancel();
      await client.close();
    }
  }
}

/// The bytes of the screenshot [file] the portal saved for this capture, and the file is removed:
/// the portal saves it among the user's pictures (GNOME: ~/Pictures/Screenshot from ….png), and a
/// picture of the screen that may show a subscription link must not stay there, one per scan.
@visibleForTesting
Future<Uint8List> takeScreenshotFile(File file) async {
  try {
    return await file.readAsBytes();
  } finally {
    try {
      await file.delete();
    } on FileSystemException {
      // a file the app may not remove (a sandbox's document portal): it is the portal's, not ours
    }
  }
}
