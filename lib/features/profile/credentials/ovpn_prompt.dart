import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/chain/notifier/chain_profile_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/ovpn_trust_store.dart';
import 'package:hiddify/features/profile/data/profile_credentials.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/widget/credentials_dialog.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'ovpn_prompt.g.dart';

/// What an OpenVPN, SSTP or OpenConnect server that refused the connection needs from the user, from the error its
/// endpoint gave up with (the core reports it as the proxy's error): a user name and password, or
/// trust in a server certificate the profile does not trust.
sealed class OvpnNeed {
  const OvpnNeed(this.proxy);
  final OutboundInfo proxy;

  /// The need of [proxy], null when it has none the user can meet.
  static OvpnNeed? of(OutboundInfo proxy) {
    if (proxy.isGroup || proxy.error.isEmpty) return null;
    if (ProfileCredentials.ovpnUntrustedFingerprint(proxy.error) case final fingerprint?) {
      return OvpnTrustNeed(proxy, fingerprint, changed: proxy.error.contains('peer fingerprint mismatch'));
    }
    if (vpnServerOf(proxy.type) != null && ProfileCredentials.ovpnAuthFailed(proxy.error)) {
      return OvpnCredentialsNeed(proxy);
    }
    return null;
  }
}

/// The server refused the user name and password, or the profile had none (AUTH_FAILED).
class OvpnCredentialsNeed extends OvpnNeed {
  const OvpnCredentialsNeed(super.proxy);
}

/// The server's certificate is not trusted: [fingerprint] (canonical) is the one it showed;
/// [changed] when the profile trusted another one.
class OvpnTrustNeed extends OvpnNeed {
  const OvpnTrustNeed(super.proxy, this.fingerprint, {required this.changed});
  final String fingerprint;
  final bool changed;
}

/// Asks the user for what an OpenVPN server of the active profile, or of the profile a chain hop
/// takes its proxies from, needs (see [OvpnNeed]), saves it
/// in the profile and connects again. It asks once for each proxy and error in a connection, and
/// again when the answer it saved is refused too (a password typed wrong).
@Riverpod(keepAlive: true)
class OvpnPrompt extends _$OvpnPrompt with AppLogger {
  final _asked = <String>{};

  /// The asked ones whose answer was saved in the profile. Connecting again with it keeps the service
  /// running, so [_asked] is not cleared: once the core has taken the profile, which shows as the
  /// error being gone, the same error is the server refusing the answer, and is asked for again.
  final _saved = <String>{};
  bool _showing = false;

  @override
  void build() {
    ref.listen(serviceRunningProvider, (previous, next) {
      if (previous != next && next == false) {
        _asked.clear();
        _saved.clear();
      }
    });
    ref.listen(mainOutboundsNotifierProvider, (_, next) => _check(next.value));
  }

  void _check(OutboundGroupList? list) {
    if (list == null || !ref.read(serviceRunningProvider)) return;
    final items = [for (final group in list.items) ...group.items, if (list.hasChainHop()) list.chainHop];
    final needs = [for (final item in items) ?OvpnNeed.of(item)];
    if (_saved.isNotEmpty) {
      // a list that still has the error may be the one from before the profile was saved
      final shown = {for (final need in needs) _key(need.proxy)};
      final gone = _saved.difference(shown);
      _asked.removeAll(gone);
      _saved.removeAll(gone);
    }
    for (final need in needs) {
      // one that was asked already does not hold back the next proxy's
      if (_asked.contains(_key(need.proxy))) continue;
      _ask(need);
      return;
    }
  }

  static String _key(OutboundInfo proxy) => '${proxy.tag}\n${proxy.error}';

  Future<void> _ask(OvpnNeed need) async {
    final key = _key(need.proxy);
    if (_showing || _asked.contains(key)) return;
    _asked.add(key);
    // from here, not from the dialog: the profile is read first, and a need that comes meanwhile
    // must not open a second dialog. It lasts until the profile is saved and connected again.
    _showing = true;
    try {
      await _askAndSave(need);
    } finally {
      _showing = false;
    }
    // a need that came meanwhile was not asked, and the list may not change again to tell it
    _check(ref.read(mainOutboundsNotifierProvider).value);
  }

  /// The profile whose OpenVPN endpoint [proxy] is, and the endpoint's tag in it: the active
  /// profile's, or, for a proxy a chain hop took from another profile (the unblocker or extra
  /// security), that profile's, under the tag it has there.
  Future<(ProfileEntity, String)?> _owner(OutboundInfo proxy) async {
    final member = chainProfileMemberOf(proxy.tag);
    final profile = member == null
        ? await ref.read(activeProfileProvider.future)
        : await ref.read(chainProfileNotifierProvider(member.hop).future);
    if (profile == null) return null;
    return (profile, member?.tag ?? proxy.tag);
  }

  Future<void> _askAndSave(OvpnNeed need) async {
    final proxy = need.proxy;
    final owner = await _owner(proxy);
    if (owner == null) return;
    final (profile, tag) = owner;
    final repo = ref.read(profileRepositoryProvider).requireValue;
    final stored = (await repo.getRawConfig(profile.id).run()).toNullable();
    if (stored == null || !ProfileCredentials.hasOvpnEndpoint(stored)) return;

    final t = ref.read(translationsProvider).requireValue;
    final c = t.pages.profiles.credentials;
    final dialogs = ref.read(dialogNotifierProvider.notifier);
    final notification = ref.read(inAppNotificationControllerProvider);
    final proxyName = proxy.tagDisplay.isNotEmpty ? proxy.tagDisplay : proxy.tag;
    // a hop's proxy is named with its profile, so the user knows which one the answer is for
    final name = tag == proxy.tag ? proxyName : '${profile.name} · $proxyName';
    // what the answer changes in the stored profile; null while the user gave none
    String? Function(String json)? change;
    switch (need) {
      case OvpnTrustNeed(:final fingerprint, :final changed):
        loggy.info("VPN [${proxy.tag}] does not trust the server certificate, asking the user");
        final trust = await dialogs.show<bool>(
          TrustCertificateDialog(
            name: name,
            fingerprint: fingerprint,
            changed: changed,
            publicKey: vpnServerOf(proxy.type) == VpnServer.openconnect,
          ),
        );
        if (trust == true) {
          change = (json) => ProfileCredentials.ovpnJsonTrusting(json, tag, fingerprint);
        }
      case OvpnCredentialsNeed():
        loggy.info("VPN [${proxy.tag}] refused the credentials, asking the user");
        final username = ProfileCredentials.ovpnUsername(stored, tag);
        final credentials = await dialogs.show<Credentials>(
          CredentialsDialog(
            title: vpnSignInTitle(t, vpnServerOf(proxy.type)),
            message: c.openvpnMsg(name: name),
            username: username,
            error: username == null ? null : c.wrong,
          ),
        );
        if (credentials != null) {
          change = (json) => ProfileCredentials.ovpnJsonWithCredentials(json, tag, credentials);
        }
    }
    if (change == null) return;

    // the dialog may have stayed open for long: the answer goes in the profile as it is now, which an
    // update of the subscription may have changed meanwhile, and nowhere when another profile took
    // its place (another active profile, or another profile of the hop), as the connection is no
    // longer this profile's
    final now = await _owner(proxy);
    final active = await ref.read(activeProfileProvider.future);
    if (now == null || active == null || now.$1.id != profile.id) return;
    final current = now.$1;
    final json = (await repo.getRawConfig(current.id).run()).toNullable();
    final updated = json == null ? null : change(json);
    if (updated == null) {
      // the user answered, but the profile has no endpoint to keep the answer in (its tag names none)
      loggy.warning("no OpenVPN endpoint [$tag] in the profile to save the change in");
      notification.showErrorToast(c.saveFailed);
      return;
    }

    final saved = await repo.offlineUpdate(current, updated).run();
    if (saved.isLeft()) {
      loggy.warning("could not save the OpenVPN change in the profile", saved.getLeft().toNullable());
      notification.showErrorToast(c.saveFailed);
      return;
    }
    if (need is OvpnTrustNeed) {
      // the certificate authority the trust puts aside: an update keeps the trust while the server
      // still sends it, and uses the new one, asking only if that fails too, once it changes
      await ref.read(ovpnTrustStoreProvider).add(current.id, ProfileCredentials.ovpnCasReplaced(json!, tag));
    }
    notification.showSuccessToast(c.saved);
    _saved.add(_key(proxy));
    // the active profile, also when the answer went in a hop's profile: the core reads that one
    // again when it builds the active profile's config. The answer the profile already had changes
    // no config, so only a restart makes the client that gave up try it again.
    await ref
        .read(connectionNotifierProvider.notifier)
        .reconnect(active, restart: ProfileCredentials.sameConfig(json!, updated));
  }
}
