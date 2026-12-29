import 'dart:async';

import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Asks for the terms of [mode]'s provider (WARP, Psiphon), with that provider's own dialog, unless
/// they were agreed to. On a decline a toast says the hop needs them. False then.
Future<bool> askChainTerms(WidgetRef ref, ChainMode mode) async {
  if (await ref.read(dialogNotifierProvider.notifier).askChainConsent(mode)) return true;
  final TranslationsEn t = ref.read(translationsProvider).requireValue;
  final String needed;
  if (mode == ChainMode.warp) {
    needed = t.errors.warp.missingLicense;
  } else {
    needed = t.errors.psiphon.missingLicense;
  }
  ref.read(inAppNotificationControllerProvider).showErrorToast(needed);
  return false;
}

/// Turns the chain [type] on with [mode], its mode now when null. The terms of the mode's provider
/// are asked for here ([askChainTerms]), before anything changes: on a decline the chain stays as it
/// was. False then.
Future<bool> turnOnChain(WidgetRef ref, ChainType type, [ChainMode? mode]) async {
  if (!await askChainTerms(ref, mode ?? ref.read(activeChainProvider).modeOf(type))) return false;
  await ref.read(chainSwitchProvider).set(ChainStatus.values.byName(type.name), mode: mode);
  return true;
}

final chainSwitchProvider = Provider<ChainSwitch>(ChainSwitch.new);

/// Changes the chain where the active profile takes it from ([activeChainProvider]): in the profile
/// when it has its own, else in the settings all the other profiles share.
class ChainSwitch with AppLogger {
  ChainSwitch(this._ref);

  final Ref _ref;

  /// Turns the chain to [status]; [mode] is the hop's new mode, null to keep it. The modes are the
  /// settings' own, whichever profile runs them; a profile picked for this one's hop alone
  /// ([UserOverride.chainProfileId]) stays until another mode is chosen here.
  Future<void> set(ChainStatus status, {ChainMode? mode}) async {
    final active = await _ref.read(activeProfileProvider.future);
    if (active != null && active.chain != null) {
      await _setInProfile(active, status, mode);
    } else {
      await _ref.read(ConfigOptions.chainStatus.notifier).update(status);
      await _saveMode(status, mode);
    }
  }

  Future<void> _saveMode(ChainStatus status, ChainMode? mode) async {
    if (mode == null) return;
    final modePreference = status.isUnblocker() ? ConfigOptions.unblockerMode : ConfigOptions.extraSecurityMode;
    await _ref.read(modePreference.notifier).update(mode);
  }

  Future<void> _setInProfile(ProfileEntity active, ChainStatus status, ChainMode? mode) async {
    final profile = await _saved(active);
    final ownHop = profile.chain?.profileId;
    // its own hop is a profile already: choosing that mode keeps it, any other takes its place
    final keepsOwnHop = ownHop != null && (mode == null || mode.isProfile());
    // extra security back on in a profile that asks for it goes back to the mode it asks for
    final asked = status.isExtraSecurity() && mode == null && !keepsOwnHop && profile.chain?.asked != null;
    final override = (profile.userOverride ?? const UserOverride()).copyWith(
      chain: asked ? null : status,
      chainProfileId: keepsOwnHop ? ownHop : null,
    );
    await _save(profile.copyWith(userOverride: override), status, keepsOwnHop ? null : mode);
  }

  /// Takes the hop of the active profile's own chain from the profile [id]; from the settings when null.
  Future<void> setOwnHopProfile(String? id) async {
    final active = await _ref.read(activeProfileProvider.future);
    if (active == null) return;
    final profile = await _saved(active);
    final override = profile.userOverride;
    final chain = override?.chain;
    if (override == null || chain == null) return;
    await _save(profile.copyWith(userOverride: override.copyWith(chainProfileId: id)), chain, null);
  }

  /// [profile] as saved now: the watched one may still be from before another change.
  Future<ProfileEntity> _saved(ProfileEntity profile) async {
    final repo = await _ref.read(profileRepositoryProvider.future);
    return (await repo.getById(profile.id).run()).toNullable() ?? profile;
  }

  /// Saves [updated], the active profile with another chain, and [mode] in the settings, and connects
  /// again.
  Future<void> _save(ProfileEntity updated, ChainStatus status, ChainMode? mode) async {
    final repo = await _ref.read(profileRepositoryProvider.future);
    final failure = (await repo.setUserOverride(updated.id, updated.userOverride!).run()).getLeft().toNullable();
    if (failure != null) {
      loggy.warning("could not save the chain of the profile", failure);
      return;
    }
    await _shown(updated);
    // before connecting again, which reads it
    await _saveMode(status, mode);
    // the engine of a widget's tap has no connection of its own: it sends the core the change itself
    // (home_widget_background), and making one here would set the app's core up for nothing
    if (_ref.exists(connectionNotifierProvider)) {
      final connection = _ref.read(connectionNotifierProvider.notifier);
      connection.following(() => connection.reconnect(updated)).ignore();
    }
  }

  /// Completes once [activeProfileProvider] tells of the chain [updated] has now, or of another
  /// profile: what comes next (a changed mode, the widget's new state) reads it there.
  Future<void> _shown(ProfileEntity updated) async {
    final shown = Completer<void>();
    final watch = _ref.listen(activeProfileProvider, (_, next) {
      if (shown.isCompleted || !next.hasValue) return;
      final active = next.value;
      if (active?.id != updated.id || active?.chain == updated.chain) shown.complete();
    }, fireImmediately: true);
    await shown.future;
    watch.close();
  }
}
