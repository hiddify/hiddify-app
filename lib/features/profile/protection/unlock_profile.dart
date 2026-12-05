import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/protection/password_dialog.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Turns an encrypted [profile] into a plain one with the decryption password its provider gave,
/// asking again while the password is wrong.
Future<void> unlockProfile(WidgetRef ref, ProfileEntity profile) async {
  final t = ref.read(translationsProvider).requireValue;
  final p = t.pages.profiles.protection;
  final dialogs = ref.read(dialogNotifierProvider.notifier);
  final notifications = ref.read(inAppNotificationControllerProvider);
  final path = ref.read(profilePathResolverProvider).file(profile.id).path;
  String? error;
  while (true) {
    final password = await dialogs.show<String>(PasswordDialog(title: p.unlock, message: p.unlockMsg, error: error));
    if (password == null) return;
    try {
      final response = await ref.read(hiddifyCoreServiceProvider).unlockConfig(path, password);
      if (response.responseCode == ResponseCode.OK) {
        ref.invalidate(profileLockProvider);
        notifications.showSuccessToast(p.unlocked);
        return;
      }
      if (!response.needPassword) {
        notifications.showErrorToast(response.message);
        return;
      }
    } catch (e) {
      notifications.showErrorToast('$e');
      return;
    }
    error = p.wrongPassword;
  }
}
