import 'dart:ffi';
import 'dart:io';
import 'dart:ui';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/features/leak_test/data/zone_countries.dart';
import 'package:hiddify/utils/custom_loggers.dart';

/// Where a guess at the user's country comes from.
enum RegionSource {
  /// The mobile network the device is on now (Android).
  network,

  /// The country of the SIM card (Android, and iOS before 16).
  sim,

  /// The device's time zone, as Asia/Tehran.
  timeZone,

  /// The region the user picked in the app.
  setting,

  /// The country of the device's language, as IR in fa-IR: many keep a language of another
  /// country, so it counts only where nothing else says otherwise.
  language,
}

class RegionHint {
  const RegionHint(this.source, this.country);
  final RegionSource source;

  /// Lower case.
  final String country;
}

/// The countries the user is likely in or from, read on the device: nothing is sent anywhere.
///
/// A DNS server or a WebRTC address there, while the proxy is elsewhere, is the user's own
/// network showing.
class RegionHints {
  const RegionHints(this.hints, {this.timeZone});
  final List<RegionHint> hints;

  /// The device's time zone as it was read (Asia/Tehran, or Windows' "Iran Standard Time"), which
  /// a browser hands to every site; null where it can not be read.
  final String? timeZone;

  /// Every country a hint other than the language names; the language's only when none does.
  Set<String> get countries {
    final strong = hints.where((h) => h.source != RegionSource.language).map((h) => h.country).toSet();
    return strong.isNotEmpty ? strong : hints.map((h) => h.country).toSet();
  }

  /// The country most hints agree on, in the order of [RegionSource] on a tie; null with none.
  String? get primary {
    final votes = <String, int>{};
    for (final hint in hints) {
      if (countries.contains(hint.country)) votes[hint.country] = (votes[hint.country] ?? 0) + 1;
    }
    if (votes.isEmpty) return null;
    final best = votes.values.reduce((a, b) => a > b ? a : b);
    return hints.firstWhere((h) => votes[h.country] == best).country;
  }

  /// What says [country], for the page to show why it thinks so.
  List<RegionSource> sourcesOf(String country) =>
      hints.where((h) => h.country == country).map((h) => h.source).toSet().toList();
}

/// Reads the device's hints at the user's country.
class RegionHintsReader with InfraLogger {
  const RegionHintsReader();

  static const _platform = MethodChannel('com.hiddify.app/platform');

  Future<RegionHints> read(Region setting) async {
    final hints = <RegionHint>[];
    void add(RegionSource source, String? country) {
      final code = country?.trim().toLowerCase() ?? '';
      // "--" is what iOS 16 answers for a carrier it no longer tells; "zz" is no country
      if (RegExp(r'^[a-z]{2}$').hasMatch(code) && code != 'zz') hints.add(RegionHint(source, code));
    }

    Map<String, dynamic>? native;
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        native = await _platform.invokeMapMethod<String, dynamic>('region_hints');
      } catch (e) {
        loggy.debug('no region hints from the platform', e);
      }
    }
    add(RegionSource.network, native?['network_country'] as String?);
    add(RegionSource.sim, native?['sim_country'] as String?);
    final zone = native?['time_zone'] as String? ?? _desktopTimeZone();
    if (zone != null) add(RegionSource.timeZone, zoneCountries[zone] ?? windowsZoneCountries[zone]);
    if (setting != Region.other) add(RegionSource.setting, setting.name);
    add(RegionSource.language, PlatformDispatcher.instance.locale.countryCode);
    return RegionHints(hints, timeZone: zone);
  }

  /// The IANA name of the time zone on macOS and Linux, and the key name (as "Iran Standard
  /// Time") on Windows; null where it can not be read.
  String? _desktopTimeZone() {
    try {
      if (Platform.isWindows) return _windowsTimeZoneKey();
      if (!Platform.isMacOS && !Platform.isLinux) return null;
      final tz = Platform.environment['TZ']?.replaceFirst(':', '');
      if (tz != null && zoneCountries.containsKey(tz)) return tz;
      final file = File('/etc/timezone');
      if (file.existsSync()) {
        final name = file.readAsStringSync().trim();
        if (zoneCountries.containsKey(name)) return name;
      }
      // a link into the zone database: /var/db/timezone/zoneinfo/Asia/Tehran on macOS
      final target = Link('/etc/localtime').targetSync();
      final at = target.indexOf('zoneinfo/');
      return at < 0 ? null : target.substring(at + 'zoneinfo/'.length);
    } catch (e) {
      loggy.debug('no time zone', e);
      return null;
    }
  }

  /// DYNAMIC_TIME_ZONE_INFORMATION's TimeZoneKeyName: the registry's name of the zone, the same in
  /// every language, where the standard name is translated.
  static String? _windowsTimeZoneKey() {
    final kernel32 = DynamicLibrary.open('kernel32.dll');
    final get = kernel32.lookupFunction<Uint32 Function(Pointer<Uint8>), int Function(Pointer<Uint8>)>(
      'GetDynamicTimeZoneInformation',
    );
    // Bias 4, StandardName 64, StandardDate 16, StandardBias 4, DaylightName 64, DaylightDate 16,
    // DaylightBias 4, TimeZoneKeyName 256 (at 172), DynamicDaylightTimeDisabled 1: 432 aligned
    final info = calloc<Uint8>(432);
    try {
      if (get(info) == 0xFFFFFFFF) return null; // TIME_ZONE_ID_INVALID
      final name = (info + 172).cast<Utf16>().toDartString();
      return name.isEmpty ? null : name;
    } finally {
      calloc.free(info);
    }
  }
}
