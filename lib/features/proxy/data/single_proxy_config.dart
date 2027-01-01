import 'dart:convert';

import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/profile/data/profile_repository.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/proxy/data/proxy_repository.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';

/// Finds the config of a running proxy in the saved profile it comes from: the active one, or the one a chain
/// hop takes its proxies from.
class RunningProxyConfig {
  const RunningProxyConfig({
    required this.profiles,
    required this.proxies,
    required this.activeProfile,
    required this.chainProfile,
  });

  final ProfileRepository profiles;
  final ProxyRepository proxies;
  final Future<ProfileEntity?> Function() activeProfile;
  final Future<ProfileEntity?> Function(ChainType hop) chainProfile;

  /// The config of the proxy that runs as [tag] alone ([singleProxyConfig]). Throws when the profile does not
  /// have it: another proxy is never given for it.
  Future<String> load(String tag) async {
    final member = chainProfileMemberOf(tag);
    final profile = await (member == null ? activeProfile() : chainProfile(member.hop));
    if (profile == null) throw StateError('no profile for the proxy [$tag]');
    final saved = await profiles.getRawConfig(profile.id).getOrElse((failure) => throw failure).run();
    // only the core can tell which of the saved proxies this one is: it may run under the tag it had before an
    // update, a hop's proxy too, whose profile is updated without a reconnection
    final savedTag = await proxies.tagInProfile(tag, saved).getOrElse((failure) => throw failure).run();
    final config = singleProxyConfig(savedTag, saved);
    if (config == null) throw StateError('proxy [$tag] not found in the profile');
    return config;
  }
}

/// A config that holds only one proxy, to share it or edit it as a profile of its own: the one with [tag] in
/// [profile], a profile as saved, and the proxies it dials through (its `detour`, and the `handshake_detour` of
/// MASQUE), so it still connects alone.
/// Null when the profile has no such proxy.
///
/// What only the running app knows is left out: a detour to one of the app's own hidden outbounds
/// (such as the TLS fragment one), and `domain_resolver`, which names a DNS server of the app.
String? singleProxyConfig(String tag, String profile) {
  final config = _decode(profile);
  if (config == null) return null;
  final match = _items(config).where((item) => item['tag'] == tag).firstOrNull;
  return match == null ? null : _extract(config, match);
}

/// The config of [proxy] alone, with the proxies it dials through, where [config] is a config (JSON)
/// that holds it, as the profile editor does. Null when [config] is not a JSON object.
String? singleProxyConfigOf(String config, Map<String, dynamic> proxy) {
  final decoded = _decode(config);
  return decoded == null ? null : _extract(decoded, proxy);
}

/// [tag] without the core's numbering of duplicate names (`name § 3`).
String baseTag(String tag) => tag.split(' § ').first.trim();

/// Tags of the app's own outbounds, which no shared config has.
bool isHiddenTag(String tag) => tag.contains('§hide§');

const _sections = ['outbounds', 'endpoints'];

Map<String, dynamic>? _decode(String? content) {
  if (content == null || content.isEmpty) return null;
  try {
    final decoded = jsonDecode(content);
    return decoded is Map<String, dynamic> ? decoded : null;
  } catch (_) {
    return null;
  }
}

Iterable<Map<String, dynamic>> _items(Map<String, dynamic> config) sync* {
  for (final section in _sections) {
    if (config[section] case final List<dynamic> list) yield* list.whereType<Map<String, dynamic>>();
  }
}

String _extract(Map<String, dynamic> config, Map<String, dynamic> proxy) {
  final byTag = {for (final item in _items(config)) '${item['tag']}': item};

  // the proxy, then each proxy it dials through, once
  final picked = <String, Map<String, dynamic>>{};
  final waiting = [proxy];
  while (waiting.isNotEmpty) {
    final next = waiting.removeAt(0);
    if (picked.containsKey('${next['tag']}')) continue;
    final item = Map<String, dynamic>.of(next)..remove('domain_resolver');
    picked['${next['tag']}'] = item;
    void follow(Map<String, dynamic> from, String key) {
      final detour = from[key];
      final through = detour is String && !isHiddenTag(detour) ? byTag[detour] : null;
      if (through == null) {
        from.remove(key);
      } else {
        waiting.add(through);
      }
    }

    follow(item, 'detour');
    follow(item, 'handshake_detour'); // of a MASQUE outbound
    if (item['masque'] case final Map<String, dynamic> masque) {
      // of a WARP endpoint; a copy, as the profile stays as it is
      follow(item['masque'] = Map<String, dynamic>.of(masque), 'handshake_detour');
    }
  }

  final endpointTags = {
    if (config['endpoints'] case final List<dynamic> list)
      for (final item in list.whereType<Map<String, dynamic>>()) '${item['tag']}',
  };
  final outbounds = <Map<String, dynamic>>[];
  final endpoints = <Map<String, dynamic>>[];
  for (final MapEntry(key: tag, value: item) in picked.entries) {
    (endpointTags.contains(tag) ? endpoints : outbounds).add(item);
  }
  // the proxy shows under its own name, not the core's numbered one
  picked.values.first['tag'] = baseTag(picked.keys.first);
  return const JsonEncoder.withIndent(
    '  ',
  ).convert({if (outbounds.isNotEmpty) 'outbounds': outbounds, if (endpoints.isNotEmpty) 'endpoints': endpoints});
}
