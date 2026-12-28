import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// This device's public key, or why there is none, in the core's words. The core makes the key the
/// first time it is asked for.
final deviceKeyProvider = FutureProvider.autoDispose<({String key, String error})>((ref) async {
  final response = await ref.read(hiddifyCoreServiceProvider).deviceKey();
  return (key: response.publicKey, error: response.error);
});

/// The settings row of this device's public key: what others encrypt with it opens on this device
/// alone. A tap copies it; it can be shown as a QR code, and replaced by a new one.
class DeviceKeyTile extends ConsumerWidget {
  const DeviceKeyTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = t.pages.profiles.protection;
    final state = ref.watch(deviceKeyProvider).value;
    final key = state?.key ?? '';
    final error = state?.error ?? '';

    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: key));
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.dialogs.qrCode.copied);
    }

    Future<void> renew() async {
      final confirmed = await ref
          .read(dialogNotifierProvider.notifier)
          .showConfirmation(title: p.newDeviceKey, message: p.newDeviceKeyMsg, icon: Icons.autorenew_rounded);
      if (!confirmed || !context.mounted) return;
      final response = await ref.read(hiddifyCoreServiceProvider).deviceKey(renew: true);
      if (!context.mounted) return;
      if (response.error.isNotEmpty) {
        ref.read(inAppNotificationControllerProvider).showErrorToast(response.error);
        return;
      }
      ref.invalidate(deviceKeyProvider);
    }

    return ListTile(
      leading: const Icon(Icons.phonelink_lock_rounded),
      title: Text(p.deviceKey),
      subtitle: Text([if (key.isNotEmpty) key, if (error.isNotEmpty) error else p.deviceKeyMsg].join('\n')),
      trailing: state == null
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // a damaged key file is mended by a new key
                IconButton(
                  icon: const Icon(Icons.autorenew_rounded, size: 18),
                  tooltip: p.newDeviceKey,
                  onPressed: renew,
                ),
                if (key.isNotEmpty) ...[
                  IconButton(
                    icon: const Icon(Icons.qr_code_rounded, size: 18),
                    tooltip: t.pages.profiles.share.mode.viewQr,
                    onPressed: () => ref
                        .read(dialogNotifierProvider.notifier)
                        .showQrCode(key, title: p.deviceKey, copyLabel: t.pages.profiles.share.copy),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    tooltip: t.pages.profiles.share.copy,
                    onPressed: copy,
                  ),
                ],
              ],
            ),
      onTap: key.isEmpty ? null : copy,
    );
  }
}
