import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:dbus/dbus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/features/qr_image/data/screen_capture.dart';

/// Starts [executable] and returns its exit code, or null when it ran past [timeout] (it is killed).
typedef ScreenToolRunner = Future<int?> Function(String executable, List<String> arguments, Duration timeout);

/// Linux: the Screenshot portal (org.freedesktop.portal.Screenshot) with `interactive`, which works
/// on Wayland and X11 where a portal backend runs. The desktop shows its own picker; the portal
/// answers with the file, or with a cancel.
///
/// Desktops without a Screenshot backend (XFCE, bare X11 window managers) fail the portal call; then
/// the first area-picking screenshot tool found on PATH is used instead.
class LinuxScreenCapture extends ScreenCapture {
  const LinuxScreenCapture();

  static const _bus = 'org.freedesktop.portal.Desktop';
  static const _screenshot = 'org.freedesktop.portal.Screenshot';

  /// Long enough to pick an area at leisure; a tool still open after it counts as a cancel.
  static const _timeout = Duration(minutes: 5);

  /// GTK's clipboard, in linux/my_application.cc: Flutter's Clipboard reads text only.
  static const _clipboard = MethodChannel('hiddify/clipboard');

  /// Tools that let the user drag an area and write it to a PNG, in the order they are tried.
  @visibleForTesting
  static const tools = <(String, List<String> Function(String file))>[
    ('gnome-screenshot', _gnomeScreenshot),
    ('spectacle', _spectacle),
    ('xfce4-screenshooter', _xfce4Screenshooter),
    ('scrot', _scrot),
    // ImageMagick; with no -window it waits for a click on a window or a dragged area
    ('import', _import),
  ];
  static List<String> _gnomeScreenshot(String file) => ['-a', '-f', file];
  static List<String> _spectacle(String file) => ['-r', '-b', '-n', '-o', file];
  static List<String> _xfce4Screenshooter(String file) => ['-r', '-s', file];
  static List<String> _scrot(String file) => ['-s', file];
  static List<String> _import(String file) => [file];

  @override
  Future<Uint8List?> clipboardImage() => _clipboard.invokeMethod<Uint8List>('image');

  @override
  Future<ScreenCaptureResult> capture() async {
    final ScreenCaptureResult portal;
    try {
      portal = await _portalCapture();
    } on DBusMethodResponseException catch (e) {
      // no portal, or one without a Screenshot backend
      return captureWithTool(portalError: 'the Screenshot portal: ${e.errorName} ${e.response.values}');
    } catch (e) {
      // no session bus at all
      return captureWithTool(portalError: 'the Screenshot portal: $e');
    }
    if (portal case ScreenCaptureFailed(:final reason)) return captureWithTool(portalError: reason);
    return portal;
  }

  Future<ScreenCaptureResult> _portalCapture() async {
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
      final signal = await response.timeout(_timeout);
      final code = signal.values[0].asUint32();
      if (code == 1) return const ScreenCaptureCancelled();
      if (code != 0) return ScreenCaptureFailed('the Screenshot portal (version $version) answered $code');
      final results = signal.values[1].asStringVariantDict();
      final uri = results['uri']?.asString();
      if (uri == null) return const ScreenCaptureFailed('the Screenshot portal answered without a file');
      return ScreenCaptured(await File(Uri.parse(uri).toFilePath()).readAsBytes());
    } on TimeoutException {
      return const ScreenCaptureCancelled();
    } finally {
      await client.close();
    }
  }

  /// The first of [tools] on PATH picks the area. Tools exit non-zero on a cancel, or leave no file
  /// (scrot, import), so either is read as a cancel: their errors are not told apart from one.
  @visibleForTesting
  static Future<ScreenCaptureResult> captureWithTool({
    required String portalError,
    String? Function(String name) find = _onPath,
    ScreenToolRunner run = _run,
  }) async {
    for (final (name, arguments) in tools) {
      final executable = find(name);
      if (executable == null) continue;
      final dir = await Directory.systemTemp.createTemp('hiddify-screen-qr');
      final file = File('${dir.path}/capture.png');
      try {
        final exitCode = await run(executable, arguments(file.path), _timeout);
        if (exitCode == 0 && await file.exists() && await file.length() > 0) {
          return ScreenCaptured(await file.readAsBytes());
        }
        return const ScreenCaptureCancelled();
      } on ProcessException {
        // found but not runnable: the next tool may be
        continue;
      } finally {
        await dir.delete(recursive: true).catchError((_) => dir);
      }
    }
    return ScreenCaptureFailed('$portalError; and no screenshot tool (${tools.map((t) => t.$1).join(', ')}) on PATH');
  }

  static String? _onPath(String name) {
    for (final dir in (Platform.environment['PATH'] ?? '').split(':')) {
      if (dir.isEmpty) continue;
      final path = '$dir/$name';
      if (File(path).existsSync()) return path;
    }
    return null;
  }

  static Future<int?> _run(String executable, List<String> arguments, Duration timeout) async {
    final process = await Process.start(executable, arguments);
    // nothing reads them otherwise, and a full pipe would block the tool
    unawaited(process.stdout.drain<void>());
    unawaited(process.stderr.drain<void>());
    try {
      return await process.exitCode.timeout(timeout);
    } on TimeoutException {
      process.kill();
      return null;
    }
  }
}
