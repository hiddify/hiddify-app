import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/screen_qr/data/qr_image_decoder.dart';
import 'package:hiddify/features/screen_qr/data/screen_capture.dart';
import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'screen_qr_notifier.g.dart';

/// Reads QR codes from the screen on desktop (hiddify-app#2446): the app hides, the system's own
/// tool lets the user pick an area, the app comes back and reads the codes in it.
///
/// The state is whether a scan is running.
@Riverpod(keepAlive: true)
class ScreenQrNotifier extends _$ScreenQrNotifier with AppLogger {
  @override
  bool build() => false;

  /// The codes the user wants to add: every code found, or the ones picked when there are several.
  /// Empty when there is nothing to add; the user has been told why.
  Future<List<String>> scan() async {
    final capture = ScreenCapture.forPlatform();
    if (state || capture == null) return const [];
    state = true;
    try {
      // before the window hides: without the permission it would hide for nothing
      if (!await _hasPermission(capture)) return const [];
      final codes = await _read(capture);
      if (codes.length < 2) return codes;
      return await ref.read(dialogNotifierProvider.notifier).showScreenQrCodes(codes) ?? const [];
    } finally {
      state = false;
    }
  }

  /// The first time only the system asks; after that the app says where to turn the permission on.
  Future<bool> _hasPermission(ScreenCapture capture) async {
    if (capture.hasPermission) return true;
    final asked = ref.read(Preferences.screenRecordingAsked.notifier);
    if (!ref.read(Preferences.screenRecordingAsked)) {
      capture.requestPermission();
      await asked.update(true);
      return false;
    }
    final t = ref.read(translationsProvider).requireValue.pages.profiles.fromScreen.permission;
    final open = await ref
        .read(dialogNotifierProvider.notifier)
        .showConfirmation(title: t.title, message: t.message, positiveBtnTxt: t.openSettings);
    if (open) await capture.openPermissionSettings();
    return false;
  }

  Future<List<String>> _read(ScreenCapture capture) async {
    final t = ref.read(translationsProvider).requireValue.pages.profiles.fromScreen;
    final toasts = ref.read(inAppNotificationControllerProvider);
    final window = ref.read(windowNotifierProvider.notifier);
    await window.hide();
    final ScreenCaptureResult result;
    try {
      // the window has to be off the screen before the system's tool takes its picture
      await Future<void>.delayed(const Duration(milliseconds: 400));
      result = await capture.capture();
    } catch (e, st) {
      loggy.warning("screen capture failed", e, st);
      toasts.showErrorToast(t.failed);
      return const [];
    } finally {
      await window.show();
    }
    switch (result) {
      case ScreenCaptureCancelled():
        return const [];
      case ScreenCaptureFailed(:final reason):
        loggy.warning("screen capture failed: $reason");
        toasts.showErrorToast(t.failed);
        return const [];
      case ScreenCaptured(:final image):
        final List<String> codes;
        try {
          codes = await decodeQrCodes(image);
        } catch (e, st) {
          loggy.warning("could not read the captured image", e, st);
          toasts.showErrorToast(t.failed);
          return const [];
        }
        loggy.debug("read ${codes.length} QR codes from the screen");
        if (codes.isEmpty) toasts.showInfoToast(t.noCode);
        return codes;
    }
  }
}
