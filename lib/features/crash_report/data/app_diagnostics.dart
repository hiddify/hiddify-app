import 'dart:io';

import 'package:grpc/grpc.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/grpc_stream_cancel.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/os_version.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Preferences whose value is a secret or names the user's own apps, networks or servers: the report
/// says only whether they are set (or how many entries a list has), never what they hold.
/// Names of older versions count too: their values stay on the device (`warp-wireguard-config`, #3023).
final _hiddenPreference = RegExp(
  'password|secret|license|token|pairing|clean-ip|report-draft|subscription_hwid|per_app_proxy_(include|exclude)_list|'
  'trusted-wifi|allowed-ips|exclude-ranges|github-proxy|selected_proxies|wireguard-config|private|psk|cookie|credential|account-id|'
  r'client-id|(^|[-_.])key($|[-_.])',
  caseSensitive: false,
);

/// A value that holds a secret under a name [_hiddenPreference] does not know: JSON with a field for
/// one, a private key in PEM, or a key of 32 bytes or more in base64. All of it is hidden. The lengths
/// and the lookbehind keep a long value from taking seconds (see `scrubReportText`).
final _secretValue = RegExp(
  r'''["'][^"']{0,64}(password|secret|token|license|private|psk|[-_]key)[^"']{0,64}["']\s*:|PRIVATE KEY-----|(?<![A-Za-z0-9+/])[A-Za-z0-9+/]{42,}=''',
  caseSensitive: false,
);

/// A longer value (a rule list, a JSON blob) is cut, so one preference cannot crowd out the logs.
const _maxPreferenceLength = 4000;

/// What the core can not know and a developer asks first: which build this is, on what system,
/// what the app thinks the connection is doing, the user's settings without secrets, the profile
/// in use without its link, what every proxy answered and which networks the device has.
///
/// Every section is gathered on its own: one that fails or times out says why, and the others
/// still make it into the report. The zip is scrubbed of addresses, links and secrets by the core
/// on top of what is left out here.
Future<Map<String, Object?>> collectAppDiagnostics(Ref ref) async {
  Future<Object?> section(Future<Object?> Function() collect) async {
    try {
      return await collect().timeout(const Duration(seconds: 5));
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  return {
    'collectedAt': DateTime.now().toUtc().toIso8601String(),
    'app': await section(() => _app(ref)),
    'system': await section(() async => _system(ref)),
    'connection': await section(() async => _connection(ref)),
    'profiles': await section(() => _profiles(ref)),
    'core': await section(() => _core(ref)),
    'proxies': await section(() => _proxies(ref)),
    'network': await section(_network),
    'settings': await section(() async => _settings(ref)),
  };
}

Future<Map<String, Object?>> _app(Ref ref) async {
  final info = await ref.read(appInfoProvider.future);
  return {
    'name': info.name,
    'version': info.version,
    'build': info.buildNumber,
    'commit': Environment.commit.isEmpty ? 'unknown' : Environment.commit,
    'release': info.release.key,
    'environment': info.environment.name,
    'portable': Environment.isPortable,
    'executable': Platform.resolvedExecutable.split(Platform.pathSeparator).last,
  };
}

Map<String, Object?> _system(Ref ref) => {
  'os': Platform.operatingSystem,
  'osVersion': currentOsVersion,
  'dart': Platform.version,
  'processors': Platform.numberOfProcessors,
  'systemLocale': Platform.localeName,
  'appLocale': ref.read(localePreferencesProvider).name,
};

Map<String, Object?> _connection(Ref ref) {
  final status = ref.read(connectionNotifierProvider);
  return {
    'status': status.value?.toString() ?? (status.hasError ? 'error: ${status.error}' : 'loading'),
    'singleChannelCore': ref.read(hiddifyCoreServiceProvider).core.isSingleChannel(),
  };
}

Future<Map<String, Object?>> _profiles(Ref ref) async {
  final count = await ref.read(profileDataSourceProvider).watchProfilesCount().first;
  final active = await ref.read(activeProfileProvider.future);
  return {
    'count': count,
    'active': switch (active) {
      null => null,
      final RemoteProfileEntity profile => {
        'type': 'remote',
        'lastUpdate': profile.lastUpdate.toUtc().toIso8601String(),
        'updateInterval': profile.options?.updateInterval.toString(),
        if (profile.subInfo case final sub?)
          'subscription': {
            'upload': sub.upload,
            'download': sub.download,
            'total': sub.total,
            'expire': sub.expire.toUtc().toIso8601String(),
            'expired': sub.isExpired,
          },
        'headers': profile.populatedHeaders?.keys.toList(),
        'hasUserOverride': profile.userOverride != null,
      },
      final LocalProfileEntity profile => {
        'type': 'local',
        'lastUpdate': profile.lastUpdate.toUtc().toIso8601String(),
        'headers': profile.populatedHeaders?.keys.toList(),
        'hasUserOverride': profile.userOverride != null,
      },
    },
  };
}

/// The core that runs the tunnel: memory, goroutines and connections tell a leak or a hang apart
/// from a network that drops everything.
Future<Map<String, Object?>> _core(Ref ref) async {
  final client = ref.read(hiddifyCoreServiceProvider).core.bgClient;
  final options = CallOptions(timeout: const Duration(seconds: 3));
  final (info, status) = await (
    client.getSystemInfo(Empty(), options: options),
    // a new listener is told the state first
    client.coreInfoListener(Empty(), options: options).cancelOnUnsubscribe.first,
  ).wait;
  return {
    // coreState in metadata.json is of the core that writes the report. On iOS and desktop another
    // one may run the tunnel, and STOPPED there while connected was read as a fault (#3161)
    'state': status.coreState.name,
    'memory': info.memory.toInt(),
    'goroutines': info.goroutines,
    'connectionsIn': info.connectionsIn,
    'connectionsOut': info.connectionsOut,
    'uplinkTotal': info.uplinkTotal.toInt(),
    'downlinkTotal': info.downlinkTotal.toInt(),
  };
}

/// Every group and proxy with what its last test answered, without its host or port: the tag
/// matches the core log's lines about it.
Future<List<Map<String, Object?>>> _proxies(Ref ref) async {
  final core = ref.read(hiddifyCoreServiceProvider).core;
  final groups = await core.bgClient
      .outboundsInfo(Empty(), options: CallOptions(timeout: const Duration(seconds: 3)))
      .cancelOnUnsubscribe
      .first;
  return [
    for (final group in groups.items)
      {
        'tag': group.tag,
        'type': group.type,
        'selected': group.selected,
        'items': [
          for (final item in group.items)
            {
              'tag': item.tag,
              'type': item.type,
              'status': item.status.name,
              'delay': item.urlTestDelay,
              if (item.hasUrlTestTime()) 'testedAt': item.urlTestTime.toDateTime().toIso8601String(),
              if (item.isSelected) 'selected': true,
              if (item.isGroup) 'group': true,
              if (item.hasIpinfo()) 'exitCountry': item.ipinfo.countryCode,
              if (item.detour.isNotEmpty) 'detour': item.detour,
              if (item.uploadSpeed != 0) 'uploadSpeed': item.uploadSpeed.toInt(),
              if (item.downloadSpeed != 0) 'downloadSpeed': item.downloadSpeed.toInt(),
            },
        ],
      },
  ];
}

/// The device's interfaces and which kinds of address each has, not the addresses: enough to see
/// a VPN or tunnel interface left behind, or a network without IPv4 or IPv6.
Future<List<Map<String, Object?>>> _network() async {
  final interfaces = await NetworkInterface.list(includeLinkLocal: true);
  return [
    for (final interface in interfaces)
      {
        'name': interface.name,
        'ipv4': interface.addresses.where((a) => a.type == InternetAddressType.IPv4).length,
        'ipv6': interface.addresses.where((a) => a.type == InternetAddressType.IPv6 && !a.isLinkLocal).length,
        'ipv6LinkLocal': interface.addresses.where((a) => a.type == InternetAddressType.IPv6 && a.isLinkLocal).length,
        'loopback': interface.addresses.any((a) => a.isLoopback),
      },
  ];
}

Map<String, Object?> _settings(Ref ref) {
  final preferences = ref.read(sharedPreferencesProvider).requireValue;
  final keys = preferences.getKeys().toList()..sort();
  return {for (final key in keys) key: _preferenceValue(key, preferences.get(key))};
}

Object? _preferenceValue(String key, Object? value) {
  final hidden =
      _hiddenPreference.hasMatch(key) ||
      switch (value) {
        final String text => _secretValue.hasMatch(text),
        final List<Object?> list => list.any((e) => _secretValue.hasMatch('$e')),
        _ => false,
      };
  if (hidden) {
    return switch (value) {
      null => null,
      final List<Object?> list => '<${list.length} entries>',
      final String text when key.endsWith('_list') => '<${text.split(';').where((e) => e.isNotEmpty).length} entries>',
      final String text when text.isEmpty => '<empty>',
      _ => '<set>',
    };
  }
  if (value is String && value.length > _maxPreferenceLength) {
    return '${value.substring(0, _maxPreferenceLength)}… <${value.length} characters>';
  }
  return value;
}
