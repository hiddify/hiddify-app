import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Turns the chain [type] on with [mode], its mode now when null. The terms of the mode's provider
/// (WARP, Psiphon) are asked for here, with that provider's own dialog, before anything changes:
/// on a decline the chain stays as it was and a toast says the hop needs them. False then.
Future<bool> turnOnChain(WidgetRef ref, ChainType type, [ChainMode? mode]) async {
  final modePreference = type.isUnblocker() ? ConfigOptions.unblockerMode : ConfigOptions.extraSecurityMode;
  // typed: `??` would infer the read as `ChainMode?` from `mode`
  final ChainMode chosen = mode ?? ref.read(modePreference);
  if (!await ref.read(dialogNotifierProvider.notifier).askChainConsent(chosen)) {
    final TranslationsEn t = ref.read(translationsProvider).requireValue;
    final String needed;
    if (chosen == ChainMode.warp) {
      needed = t.errors.warp.missingLicense;
    } else {
      needed = t.errors.psiphon.missingLicense;
    }
    ref.read(inAppNotificationControllerProvider).showErrorToast(needed);
    return false;
  }
  await ref.read(ConfigOptions.chainStatus.notifier).update(ChainStatus.values.byName(type.name));
  await ref.read(modePreference.notifier).update(chosen);
  return true;
}
