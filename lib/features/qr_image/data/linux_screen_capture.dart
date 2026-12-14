import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:dbus/dbus.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/features/qr_image/data/screen_capture.dart';

/// Linux: the Screenshot portal (org.freedesktop.portal.Screenshot) with `interactive`, which works
/// on Wayland and X11 where a portal backend runs. The desktop shows its own picker; the portal
/// answers with the file, or with a cancel.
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
    final client = DBusClient.session();
    try {
      final portal = DBusRemoteObject(client, name: _bus, path: DBusObjectPath('/org/freedesktop/portal/desktop'));
      // also connects, which gives the client the name the request path is made of
      final version = (await portal.getProperty(_screenshot, 'version', signature: DBusSignature('u'))).asUint32();
      final token = 'hiddify${Random().nextInt(1 << 31)}';
      final sender = client.uniqueName.substring(1).replaceAll('.', '_');
      final request = DBusRemoteObject(
        client,
        name: _bus,
        path: DBusObjectPath('/org/freedesktop/portal/desktop/request/$sender/$token'),
      );
      // listen before calling, or a fast answer is missed
      final response = DBusRemoteObjectSignalStream(
        object: request,
        interface: 'org.freedesktop.portal.Request',
        name: 'Response',
        signature: DBusSignature('ua{sv}'),
      ).first;
      await portal.callMethod(_screenshot, 'Screenshot', [
        const DBusString(''),
        DBusDict.stringVariant({'handle_token': DBusString(token), 'interactive': const DBusBoolean(true)}),
      ], replySignature: DBusSignature('o'));
      final signal = await response.timeout(const Duration(minutes: 5));
      final code = signal.values[0].asUint32();
      if (code == 1) return const ScreenCaptureCancelled();
      if (code != 0) return ScreenCaptureFailed('the Screenshot portal (version $version) answered $code');
      final results = signal.values[1].asStringVariantDict();
      final uri = results['uri']?.asString();
      if (uri == null) return const ScreenCaptureFailed('the Screenshot portal answered without a file');
      return ScreenCaptured(await File(Uri.parse(uri).toFilePath()).readAsBytes());
    } on TimeoutException {
      return const ScreenCaptureCancelled();
    } on DBusMethodResponseException catch (e) {
      return ScreenCaptureFailed('the Screenshot portal: ${e.errorName} ${e.response.values}');
    } finally {
      await client.close();
    }
  }
}
