import 'dart:typed_data';

import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/qr_image/data/qr_image_decoder.dart';
import 'package:hiddify/features/qr_image/data/screen_capture.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'qr_image_notifier.g.dart';

/// Reads the QR codes in an image (hiddify-app#2446, #2900): on desktop, which has no camera, an area of
/// the screen the user picks or the image on the clipboard; anywhere, an image file.
///
/// Each returns the codes the user wants to add: every code found, or the ones picked when there are
/// several. Empty when there is nothing to add; the user has been told why.
///
/// The state is whether a read is running.
@Riverpod(keepAlive: true)
class QrImageNotifier extends _$QrImageNotifier with AppLogger {
  @override
  bool build() => false;

  /// An area of the screen the user picks; empty on a cancel.
  Future<List<String>> screen() async =>
      await _run(() async {
        final system = ScreenCapture.forPlatform();
        if (system == null) return const [];
        final image = await _fromScreen(system);
        if (image == null) return const [];
        return _decode(image, noCode: _t.pages.profiles.qrImage.noCode);
      }) ??
      const [];

  /// The image on the clipboard; null when the clipboard holds no image.
  Future<List<String>?> clipboard() => _run(() async {
    final Uint8List? image;
    try {
      image = await ScreenCapture.forPlatform()?.clipboardImage();
    } catch (e, st) {
      loggy.warning("could not read the clipboard", e, st);
      _toasts.showErrorToast(_t.pages.profiles.qrImage.unreadable);
      return const [];
    }
    return image == null ? null : _decode(image, noCode: _t.pages.profiles.qrImage.noCode);
  });

  /// An image file the user picked; it works on a phone too.
  Future<List<String>> image(Uint8List image) async =>
      await _run(() => _decode(image, noCode: _t.pages.profiles.addFrom.fileEmpty)) ?? const [];

  /// One read at a time; the user picks when there are several codes.
  Future<List<String>?> _run(Future<List<String>?> Function() read) async {
    if (state) return const [];
    state = true;
    try {
      final codes = await read();
      if (codes == null || codes.length < 2) return codes;
      return await ref.read(dialogNotifierProvider.notifier).showQrCodes(codes) ?? const [];
    } finally {
      state = false;
    }
  }

  Translations get _t => ref.read(translationsProvider).requireValue;

  InAppNotificationController get _toasts => ref.read(inAppNotificationControllerProvider);

  /// The area the user picks; null on a cancel or a failure (the user was told).
  Future<Uint8List?> _fromScreen(ScreenCapture system) async {
    // before the window hides: without the permission it would hide for nothing
    if (!await _hasPermission(system)) return null;
    final window = ref.read(windowNotifierProvider.notifier);
    await window.hide();
    final ScreenCaptureResult result;
    try {
      // the window has to be off the screen before the system's tool takes its picture
      await Future<void>.delayed(const Duration(milliseconds: 400));
      result = await system.capture();
    } catch (e, st) {
      loggy.warning("screen capture failed", e, st);
      _toasts.showErrorToast(_t.pages.profiles.qrImage.failed);
      return null;
    } finally {
      await window.show();
    }
    switch (result) {
      case ScreenCaptured(:final image):
        return image;
      case ScreenCaptureCancelled():
        return null;
      case ScreenCaptureFailed(:final reason):
        loggy.warning("screen capture failed: $reason");
        _toasts.showErrorToast(_t.pages.profiles.qrImage.failed);
        return null;
      case ScreenCaptureUnsupported(:final reason):
        loggy.warning("this desktop cannot capture the screen: $reason");
        _toasts.showErrorToast(_t.pages.profiles.qrImage.unsupported);
        return null;
    }
  }

  /// The first time only the system asks; after that the app says where to turn the permission on.
  Future<bool> _hasPermission(ScreenCapture system) async {
    if (system.hasPermission) return true;
    if (!ref.read(Preferences.screenRecordingAsked)) {
      system.requestPermission();
      await ref.read(Preferences.screenRecordingAsked.notifier).update(true);
      return false;
    }
    final t = _t.pages.profiles.qrImage.permission;
    final open = await ref
        .read(dialogNotifierProvider.notifier)
        .showConfirmation(title: t.title, message: t.message, positiveBtnTxt: t.openSettings);
    if (open) await system.openPermissionSettings();
    return false;
  }

  /// [noCode] is told when the image holds no code: each source says what else it takes.
  Future<List<String>> _decode(Uint8List image, {required String noCode}) async {
    final List<String> codes;
    try {
      codes = await decodeQrCodes(image);
    } catch (e, st) {
      loggy.warning("could not read the image", e, st);
      _toasts.showErrorToast(_t.pages.profiles.qrImage.unreadable);
      return const [];
    }
    loggy.debug("read ${codes.length} QR codes");
    if (codes.isEmpty) _toasts.showInfoToast(noCode);
    return codes;
  }
}
