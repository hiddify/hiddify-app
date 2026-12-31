import 'dart:convert';
import 'dart:math';

import 'package:dartx/dartx.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';

part 'profile_entity.freezed.dart';
part 'profile_entity.g.dart';

enum ProfileType { remote, local }

/// A profile's own chain: what the user [chosen] for it ([UserOverride.chain]), the extra security
/// mode the profile itself [asked] for, which counts while the user chose nothing, and the profile the
/// user picked for the chosen chain's hop ([UserOverride.chainProfileId]), null for the settings' hop.
typedef ProfileChain = ({ChainStatus? chosen, ChainMode? asked, String? profileId});

@freezed
sealed class ProfileEntity with _$ProfileEntity {
  const ProfileEntity._();

  const factory ProfileEntity.remote({
    required String id,
    required bool active,
    required String name,
    required String url,
    required DateTime lastUpdate,
    ProfileOptions? options,
    SubscriptionInfo? subInfo,
    // `profile-web-page-url` / `support-url` headers; independent of subInfo,
    // which only exists when the `subscription-userinfo` header is present.
    // Custom IP lookup uses `ipinfo-url` in [populatedHeaders] only.
    String? webPageUrl,
    String? supportUrl,
    Map<String, dynamic>? populatedHeaders,
    UserOverride? userOverride,
    @Default(false) bool pinned,
  }) = RemoteProfileEntity;

  const factory ProfileEntity.local({
    required String id,
    required bool active,
    required String name,
    required DateTime lastUpdate,
    Map<String, dynamic>? populatedHeaders,
    UserOverride? userOverride,
    @Default(false) bool pinned,
  }) = LocalProfileEntity;

  String profileOverride() =>
      ProfileParser.profileOverride(populatedHeaders: populatedHeaders, userOverride: userOverride);

  /// The profile as a chain hop runs it: with the filter for that ([UserOverride.hopFilter]) in place of
  /// the one it has as the main profile. Only to read or edit that filter, never to save as it is.
  ProfileEntity get asHop => copyWith(userOverride: userOverride?.hopFilter);

  /// Which of the profile's proxies a chain hop runs, as the core takes it (hiddify-core
  /// config.ChainProfileFilter).
  Map<String, dynamic> get hopFilter =>
      ProfileParser.hopFilter(populatedHeaders: populatedHeaders, hopFilter: userOverride?.hopFilter);

  /// The profile's own chain; null when it takes the settings' one.
  ProfileChain? get chain {
    final chosen = userOverride?.chain;
    final asked = ProfileParser.askedExtraSecurity(populatedHeaders: populatedHeaders, userOverride: userOverride);
    if (chosen == null && asked == null) return null;
    // the picked profile belongs to the user's own choice of a chain, never to one the subscription asks for
    return (chosen: chosen, asked: asked, profileId: chosen == null ? null : userOverride?.chainProfileId);
  }

  /// Every proxy of the profile is serverless: it connects straight to the sites, with no server between
  /// (the `serverless` header, set in [ProfileParser.withServerless]).
  bool get isServerless => ProfileParser.serverlessHeader(populatedHeaders?['serverless']);
}

@freezed
abstract class ProfileOptions with _$ProfileOptions {
  const factory ProfileOptions({@Default(Duration.zero) Duration updateInterval}) = _ProfileOptions;
}

@freezed
abstract class SubscriptionInfo with _$SubscriptionInfo {
  const SubscriptionInfo._();

  const factory SubscriptionInfo({
    required int upload,
    required int download,
    required int total,
    required DateTime expire,
  }) = _SubscriptionInfo;

  bool get isExpired => expire <= DateTime.now();

  // The parser stores "no expiry" as the [ProfileParser.infiniteTimeThreshold] sentinel, not a date to show.
  bool get hasNoExpiry => expire.millisecondsSinceEpoch >= ProfileParser.infiniteTimeThreshold * 1000;

  int get consumption => upload + download;
  int get remainingBW => total - consumption;
  double get remainingBWratio => (remainingBW / total).clamp(0, 1);
  double get ratio => (consumption / total).clamp(0, 1);

  Duration get remaining => expire.difference(DateTime.now());
  double get remainingRatio => min(remaining.inDays, 30) / 30;
}

const int latestUserOverrideVersion = 3;

/// Per-profile preference for elevated admin_bgservice on Windows/Linux.
enum UserAdminPreference {
  /// Ask when optional admin is needed (Mode C).
  unset,

  /// Skip the dialog and use admin_bgservice.
  preferAdmin,

  /// Skip the dialog and continue without admin (strip privileged features).
  preferNoAdmin,
}

@freezed
abstract class UserOverride with _$UserOverride {
  const UserOverride._();

  const factory UserOverride({
    @Default(latestUserOverrideVersion) int version,
    String? name,
    @Default(false) bool isAutoUpdateDisable,
    // hours
    int? updateInterval,

    /// Single extra-security mode — `warp` or `psiphon`. They share one slot
    /// because the core runs one chain mode at a time, mirroring the
    /// `extra-security` subscription header.
    String? extraSecurity,

    /// The chain the user chose for this profile, over [extraSecurity], the subscription's
    /// `extra-security` header and the app's own chain: off, extra security or the unblocker. How the
    /// hop runs (WARP, Psiphon, ...) comes from the settings. Null until the user chose. Never set from a
    /// subscription.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) ChainStatus? chain,

    /// The profile the hop of [chain] takes its proxies from, for this profile alone: the hop then runs
    /// in [ChainMode.profile], whatever the settings say. Null takes the settings' hop. Kept while
    /// [chain] is off, for when it is turned on again. Never set from a subscription.
    String? chainProfileId,

    /// Enables TLS fragmentation using the user's own configured size/sleep.
    /// Unlike the `fragment` subscription header it carries no values, since
    /// the user's settings already hold them.
    bool? enableFragment,

    /// How many of the profile's proxies run: the fastest of them by their first pings, the others
    /// stopped; -1 runs them all. Null until the user chose, and then the subscription's `keep-top`
    /// header decides, or the user is asked when the profile is big (see keep_top.dart).
    int? keepTop,

    /// Lets keep top pick the fastest before every proxy is tested: once the ones still to test
    /// were slower last time, and every one not tested in the last day has been. Null is on.
    bool? keepTopQuick,

    /// Ends keep top's pick as soon as [keepTop] proxies answer, without testing the others: for
    /// a large profile of which few work. Null is off.
    bool? keepTopFirstFound,

    /// With only the working ones to run (`keepTop` -2), the most of them: the first that answer
    /// (`keep-top-max`). Null for no limit.
    int? keepTopMax,

    /// The countries keep top keeps proxies of (two-letter codes); null or empty for any.
    List<String>? keepTopCountries,

    /// Keeps only the proxies whose server is in the country of their exit
    /// (`keep-top-same-country`). Null is off.
    bool? keepTopSameCountry,

    /// The protocols (sing-box types: `vless`, `hysteria2`, ...) of the profile's proxies that run,
    /// and only them; null or empty for any. None of them left, they all run.
    List<String>? keepTopProtocols,

    /// The transports (`tcp`, `ws`, `grpc`, `xhttp`, ...) of the profile's proxies that run, and
    /// only them; a proxy with no transport to choose is of none. Null or empty for any.
    List<String>? keepTopTransports,

    /// The security (`reality`, `tls`, `none`) of the profile's proxies that run, and only them; a
    /// proxy with no security to choose is of none. Null or empty for any (`keep-top-security`).
    List<String>? keepTopSecurity,

    /// The ports of the servers of the profile's proxies that run, and only them; a proxy with no single
    /// port (WARP, port hopping) is on none. Null or empty for any (`keep-top-ports`).
    List<int>? keepTopPorts,

    /// The ping limit in milliseconds: keep top keeps only the proxies that answer within it, and
    /// rests the slower ones like the ones that do not answer (`keep-top-max-ping`). Null for none.
    int? keepTopMaxPing,

    /// The tags of the profile's proxies keep top keeps loaded whatever their ping, beside the
    /// fastest: the ones the user asked for in a proxy's details.
    List<String>? keepTopPinned,

    /// The tags of the profile's proxies the user chose to run, and only them, whatever [keepTop]
    /// says, while any of them is still in the profile. Null until the user chose some.
    List<String>? keepTags,

    /// The profile's filter, which the core applies each time it builds the config, so it holds
    /// through every subscription update (hiddify-core config.FilteredProxies). [keepNames]: only
    /// the proxies whose name matches one of them run; [dropNames]: those whose name matches one
    /// are dropped. Each is a regular expression without case, or plain text when it is not a
    /// valid one. Null or empty for none.
    List<String>? keepNames,
    List<String>? dropNames,

    /// The protocols (sing-box types) whose proxies alone run ([keepProtocols]) or are dropped
    /// ([dropProtocols]); null or empty for any.
    List<String>? keepProtocols,
    List<String>? dropProtocols,

    /// The countries (two-letter codes), by the flag in a proxy's name, whose proxies alone run
    /// ([keepCountries]) or are dropped ([dropCountries]); null or empty for any.
    List<String>? keepCountries,
    List<String>? dropCountries,

    /// Drops the proxies the app marks insecure. Null is off.
    bool? dropInsecure,

    /// Drops a proxy that is the same as one before it under another name. Null is off.
    bool? dropDuplicates,

    /// Which of the profile's proxies run while a chain hop (extra security, the unblocker) takes its
    /// proxies from this profile: the filter fields above, from [keepTop] on, for the hop alone. The
    /// profile's own filter does not count there, nor this one while it is the main profile. Null
    /// until the user chose: then as a profile whose filter was never touched.
    UserOverride? hopFilter,

    /// The password that opens the content of the subscription, when its server sends it locked with one:
    /// the user gave it once, and every update needs it. Never sent to the core as an option.
    String? openingPassword,

    /// Windows/Linux: whether to prefer elevated admin_bgservice for privileged
    /// proxy features. Subscription sync must not overwrite this field.
    @Default(UserAdminPreference.unset) UserAdminPreference adminPreference,
  }) = _UserOverride;

  factory UserOverride.fromJson(Map<String, Object?> json) => _$UserOverrideFromJson(json);

  String toStr() => jsonEncode(toJson());

  /// This one, as it is stored now, with only what the user changed between [opened] and [edited]: a page may be
  /// open for long, and the rest may have been changed elsewhere meanwhile.
  UserOverride withEdits({required UserOverride? opened, required UserOverride edited}) {
    Map<String, dynamic> fields(UserOverride override) => jsonDecode(override.toStr()) as Map<String, dynamic>;
    final before = fields(opened ?? const UserOverride());
    final after = fields(edited);
    final merged = fields(this);
    for (final key in {...before.keys, ...after.keys}) {
      if (jsonEncode(before[key]) != jsonEncode(after[key])) merged[key] = after[key];
    }
    return UserOverride.fromJson(merged);
  }

  static UserOverride? fromStr(String? str) {
    if (str != null) {
      final m = (jsonDecode(str) as Map).cast<String, Object?>();
      return UserOverride.fromJson(_migrate(m));
    }
    return null;
  }

  static Map<String, dynamic> _migrate(Map<String, Object?> json) {
    final version = json['version'] as int? ?? 1;

    if (version < 2) {
      // v1 -> v2: the `enableWarp` / `enablePsiphon` booleans become a single
      // `extraSecurity` mode, since only one chain mode can run. Psiphon wins
      // when both were on, matching v1 behaviour where it overrode warp.
      if (json.remove('enableWarp') == true) json['extraSecurity'] = 'warp';
      if (json.remove('enablePsiphon') == true) json['extraSecurity'] = 'psiphon';
    }
    // v2 -> v3: add adminPreference (defaults to unset).
    json['adminPreference'] ??= 'unset';
    json['version'] = latestUserOverrideVersion;
    return json;
  }
}
