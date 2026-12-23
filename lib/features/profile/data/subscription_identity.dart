import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/utils/preferences_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// What a subscription request tells the provider: the user agent a panel picks the format of the
/// subscription by, and the device id (HWID) a panel limits the devices of a subscription by, in
/// the x-hwid header Remnawave, Marzban forks and other panels read
/// (https://docs.rw/features/hwid-device-limit). Nothing else about the device is sent.
@immutable
class SubscriptionIdentity {
  const SubscriptionIdentity({
    required this.userAgent,
    this.otherUserAgents = const [],
    this.hwidBase,
    this.hwidPerHost = true,
  });

  final String userAgent;

  /// The clients the core asks as too when [userAgent] gets few proxies or none, to keep the answer
  /// with the most: a panel may not know this app. None when the user chose the user agent.
  final List<String> otherUserAgents;

  /// The device id the user set or the app made; null when the user turned it off.
  final String? hwidBase;

  /// Whether each host is sent an id of its own made from [hwidBase], or [hwidBase] itself: the
  /// user turns it off to send the HWID another app had, which the panel already knows.
  final bool hwidPerHost;

  /// The headers of a request to [url]: the device id it is sent, none when it is off.
  Map<String, String> headersFor(String url) {
    final base = hwidBase;
    if (base == null) return const {};
    return {'x-hwid': hwidPerHost ? hwidForHost(base, Uri.tryParse(url.trim())?.host ?? '') : base};
  }
}

abstract class SubscriptionPreferences {
  /// The user agent of subscription requests, empty for the app's own. The common ones are offered,
  /// for a panel that gives a format the app reads only to some clients.
  static final userAgent = PreferencesNotifier.create<String, String>(
    "subscription_user_agent",
    "",
    possibleValues: commonUserAgents,
  );

  /// Whether subscription requests carry the device id headers.
  static final sendHwid = PreferencesNotifier.create<bool, bool>("subscription_send_hwid", true);

  /// Whether each subscription domain is sent a device id of its own, made from [hwid], or [hwid]
  /// itself to all of them.
  static final uniqueHwid = PreferencesNotifier.create<bool, bool>("subscription_unique_hwid", true);

  /// What the device id of each subscription is made from: random, made on first use and kept, so
  /// a panel counts this install as one device. A reset makes a new one, and every subscription's
  /// device id changes with it.
  static final hwid = PreferencesNotifier.create<String, String>(
    _hwidKey,
    "",
    defaultValueFunction: (ref) {
      final preferences = ref.read(sharedPreferencesProvider).requireValue;
      final stored = preferences.getString(_hwidKey);
      if (stored != null && isValidHwid(stored)) return stored;
      final made = newHwid();
      preferences.setString(_hwidKey, made);
      return made;
    },
    validator: isValidHwid,
  );

  static const _hwidKey = "subscription_hwid";
}

/// User agents panels know, by the format they answer with: Clash YAML, sing-box JSON, or links
/// (some answer an Xray JSON to the newer v2rayNG and v2rayN). The app reads all of them.
const commonUserAgents = [
  'mihomo/1.19.12',
  'clash-verge/v2.3.1',
  'ClashMetaForAndroid/2.11.13',
  'sing-box 1.12.0',
  'SFA/1.12.0 (sing-box 1.12.0)',
  'Xray/25.6.8',
  'v2rayNG/1.10.16',
  'v2rayN/7.13.2',
  'Happ/3.6.0',
  'Streisand/1.6.48',
  'Shadowrocket/2070',
];

/// The clients a subscription is asked for as when the app's own user agent gets few proxies or none, one
/// for each format a panel may give: Xray or links, Clash YAML, links. Of [commonUserAgents].
const fallbackUserAgents = ['Happ/3.6.0', 'mihomo/1.19.12', 'v2rayNG/1.10.16'];

/// The longest user agent and device id the settings take.
const maxSubscriptionHeaderLength = 256;

/// One that a header can carry as it is: printable ASCII, no line breaks.
bool isValidUserAgent(String value) =>
    value.length <= maxSubscriptionHeaderLength && RegExp(r'^[\x20-\x7E]*$').hasMatch(value);

/// Printable ASCII without spaces.
bool isValidHwid(String value) =>
    value.length <= maxSubscriptionHeaderLength && RegExp(r'^[\x21-\x7E]+$').hasMatch(value);

/// 24 random letters and digits: no hardware id goes into it, so it says nothing about the device
/// beyond this install.
String newHwid({Random? random}) {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  final rnd = random ?? Random.secure();
  return String.fromCharCodes(List.generate(24, (_) => alphabet.codeUnitAt(rnd.nextInt(alphabet.length))));
}

/// The device id sent to [host]: an HMAC of the host with [base] as its key, so each host has its
/// own and two providers cannot tell they see the same device, while one provider sees the same id
/// on every update. 32 hex digits, which Remnawave takes (`[a-zA-Z0-9=-]{10,64}`).
String hwidForHost(String base, String host) =>
    Hmac(sha256, utf8.encode(base)).convert(utf8.encode(host.toLowerCase())).toString().substring(0, 32);

final subscriptionIdentityProvider = Provider<SubscriptionIdentity>((ref) {
  final custom = ref.watch(SubscriptionPreferences.userAgent).trim();
  final userAgent = custom.isNotEmpty ? custom : ref.watch(appInfoProvider).requireValue.userAgent;
  final otherUserAgents = custom.isNotEmpty ? const <String>[] : fallbackUserAgents;
  if (!ref.watch(SubscriptionPreferences.sendHwid)) {
    return SubscriptionIdentity(userAgent: userAgent, otherUserAgents: otherUserAgents);
  }
  return SubscriptionIdentity(
    userAgent: userAgent,
    otherUserAgents: otherUserAgents,
    hwidBase: ref.watch(SubscriptionPreferences.hwid),
    hwidPerHost: ref.watch(SubscriptionPreferences.uniqueHwid),
  );
});
