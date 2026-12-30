import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show ProviderListenable;
import 'package:meta/meta.dart';

/// The chain a connection to a profile runs with: the profile's own ([ProfileEntity.chain]) over the
/// settings' one, as [ProfileEntity.profileOverride] puts it over them for the core.
@immutable
class ActiveChain {
  const ActiveChain({required this.status, required this.extraSecurityMode, required this.unblockerMode});

  /// The chain of a profile whose own is [own]; the settings are read with [read].
  factory ActiveChain.of(T Function<T>(ProviderListenable<T>) read, ProfileChain? own) {
    final settings = read(ConfigOptions.chainStatus);
    final asked = own?.asked;
    // the profile picked for this one's hop: whichever chain is on takes its proxies from it
    final ownHop = own?.profileId != null;
    return ActiveChain(
      status: own?.chosen ?? (asked != null ? ChainStatus.extraSecurity : settings),
      // a mode the profile asks for counts until the user chose for the profile. While that choice has
      // extra security off, it is the mode turning it on goes back to (ChainSwitch.set)
      extraSecurityMode: ownHop
          ? ChainMode.profile
          : own?.chosen == ChainStatus.extraSecurity || asked == null
          ? read(ConfigOptions.extraSecurityMode)
          : asked,
      unblockerMode: ownHop ? ChainMode.profile : read(ConfigOptions.unblockerMode),
    );
  }

  final ChainStatus status;

  /// The mode extra security runs with, or would once turned on; [unblockerMode] likewise.
  final ChainMode extraSecurityMode;
  final ChainMode unblockerMode;

  ChainMode modeOf(ChainType type) => type.isUnblocker() ? unblockerMode : extraSecurityMode;

  /// Whether [type] is on and takes its proxies from a profile.
  bool runsProfile(ChainType type) => type.isEnable(status) && modeOf(type).isProfile();

  /// The mode of the hop that runs; extra security's while the chain is off.
  ChainMode get hopMode => status.isUnblocker() ? unblockerMode : extraSecurityMode;

  @override
  bool operator ==(Object other) =>
      other is ActiveChain &&
      other.status == status &&
      other.extraSecurityMode == extraSecurityMode &&
      other.unblockerMode == unblockerMode;

  @override
  int get hashCode => Object.hash(status, extraSecurityMode, unblockerMode);
}

/// The chain of the active profile: what every switch, badge and ping of the app reads, never
/// [ConfigOptions.chainStatus] itself, which a profile may not follow. ChainSwitch changes it.
final activeChainProvider = Provider<ActiveChain>(
  (ref) => ActiveChain.of(ref.watch, ref.watch(activeProfileProvider.select((profile) => profile.value?.chain))),
);
