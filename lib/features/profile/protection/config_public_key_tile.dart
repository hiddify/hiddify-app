import 'package:flutter/services.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The public key providers encrypt configs for this app with, as the core reports it.
final configPublicKeyProvider = FutureProvider.autoDispose<String>((ref) async {
  final response = await ref.read(hiddifyCoreServiceProvider).configInspect('');
  return response.publicKey;
});

/// A read-only settings row with the config encryption public key; a tap copies it.
class ConfigPublicKeyTile extends ConsumerWidget {
  const ConfigPublicKeyTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = t.pages.profiles.protection;
    final key = ref.watch(configPublicKeyProvider).value ?? '';
    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: key));
      ref.read(inAppNotificationControllerProvider).showSuccessToast(t.dialogs.qrCode.copied);
    }

    return ListTile(
      leading: const Icon(Icons.key_rounded),
      title: Text(p.publicKey),
      subtitle: Text(key.isEmpty ? p.publicKeyMsg : '$key\n${p.publicKeyMsg}'),
      // the same button as the device id row above, so both copy icons line up
      trailing: key.isEmpty
          ? null
          : IconButton(
              icon: const Icon(Icons.copy_rounded, size: 18),
              tooltip: t.pages.profiles.share.copy,
              onPressed: copy,
            ),
      onTap: key.isEmpty ? null : copy,
    );
  }
}
