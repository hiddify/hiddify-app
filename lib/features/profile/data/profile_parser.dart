import 'dart:convert';
import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/core/model/optional_range.dart';
import 'package:hiddify/features/profile/data/profile_data_mapper.dart';
import 'package:hiddify/features/profile/data/subscription_identity.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/singbox/model/singbox_proxy_type.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:meta/meta.dart';

/// parse profile subscription url and headers for data
///
/// ***name parser hierarchy:***
/// - UserOverride.name
/// - `profile-title` header
/// - `content-disposition` header
/// - url fragment (remote only, example: `https://example.com/config#user`) -> name=`user`
/// - url filename extension (remote only, example: `https://example.com/config.json`) -> name=`config`
/// - if none of these methods return a non-blank string, switch(profileType)
/// - remote:  fallback to `Remote Profile`
/// - local: keep the existing name, otherwise extract it from content by protocol()
///
/// Note: the url-based steps (fragment, filename) apply to remote profiles only,
/// since local profiles have no url. Every step treats a whitespace-only result
/// as blank, so it falls through to the next step.

/// Downloads a URL in the core with the user agent and headers given; [cancel] completing stops it.
typedef CoreFetch =
    Future<FetchUrlResponse> Function(String url, SubscriptionIdentity identity, {required Future<void> cancel});

/// The user agent and device headers of a subscription request, as the settings have them now.
typedef SubscriptionIdentityReader = Future<SubscriptionIdentity> Function();

/// Told that a download attempt failed with [failure] and attempt [next] of [of] begins.
typedef DownloadRetryCallback = void Function(ProfileDownloadFailure failure, int next, int of);

/// Told what the server sent for a subscription, before it is read: its body and its headers.
typedef ReceivedCallback = void Function(ReceivedSubscription received);

/// The longest update interval a subscription can ask for, in hours: a year.
const maxUpdateIntervalHours = 24 * 365;

class ProfileParser with InfraLogger {
  // Synthetic sentinel assigned to `total` for "unlimited" traffic (subscription-userinfo total=0 or
  // missing). It MUST stay above the 10 TB "unlimited" threshold the UI uses to decide whether to show
  // "∞" (isInfinitSize() in lib/utils/number_formatters.dart, and profile_tile.dart). The previous
  // value (~857 GiB) was below that gate, so total=0 rendered as a finite cap / "quota exceeded".
  // See https://github.com/hiddify/hiddify-app/issues/1974 . 1000 TiB.
  static const infiniteTrafficThreshold = 1_099_511_627_776_000;
  static const infiniteTimeThreshold = 92_233_720_368;

  // 2001-09-09, in seconds. `expire` is a UNIX timestamp; a smaller value cannot be a real expiry
  // (a panel that sends a duration such as `expire=7` produces one), so it is read as unknown.
  static const minimumExpireTimestamp = 1_000_000_000;
  static const allowedOverrideConfigs = [
    'ipv6-mode',
    'connection-test-url',
    'ipinfo-url',
    'direct-dns-address',
    'remote-dns-address',
    'tls-tricks',
    'chain-status',
    'extra-security',
    'unblocker',
    'keep-top',
    'keep-top-max',
    'keep-top-quick',
    'keep-top-first-found',
    'keep-top-countries',
    'keep-top-same-country',
    'keep-top-protocols',
    'keep-top-transports',
    'keep-top-security',
    'keep-top-max-ping',
    'keep-top-pinned',
    'keep-tags',
    ...filterKeys,
    'block-quic',
  ];

  /// The core's keys of a profile's filter (hiddify-core config.FilteredProxies): the user's alone.
  static const filterKeys = [
    'keep-names',
    'drop-names',
    'keep-protocols',
    'drop-protocols',
    'keep-countries',
    'drop-countries',
    'drop-insecure',
    'drop-duplicates',
  ];

  /// The core's keys of what a chain hop runs of its profile (hiddify-core config.ChainProfileFilter).
  static const hopFilterKeys = [
    'keep-top',
    'keep-top-max',
    'keep-top-quick',
    'keep-top-first-found',
    'keep-top-countries',
    'keep-top-same-country',
    'keep-top-protocols',
    'keep-top-transports',
    'keep-top-security',
    'keep-top-max-ping',
    'keep-top-pinned',
    'keep-tags',
    ...filterKeys,
  ];

  /// [hopFilter] as the core takes it, read as a main profile's is: the subscription's `keep-top` counts
  /// until the user chose.
  static Map<String, dynamic> hopFilter({
    required Map<String, dynamic>? populatedHeaders,
    required UserOverride? hopFilter,
  }) {
    final all = jsonDecode(profileOverride(populatedHeaders: populatedHeaders, userOverride: hopFilter)) as Map;
    return {
      for (final key in hopFilterKeys)
        if (all.containsKey(key)) key: all[key],
    };
  }

  /// The core's keys for the profile's filter in [userOverride] (hiddify-core config.FilteredProxies):
  /// only the rules that are set, the name patterns without blank ones.
  static Map<String, dynamic> filterOverride(UserOverride? userOverride) {
    List<String> patterns(List<String>? values) => [
      for (final value in values ?? const <String>[])
        if (value.trim().isNotEmpty) value.trim(),
    ];
    return {
      if (patterns(userOverride?.keepNames) case final names when names.isNotEmpty) 'keep-names': names,
      if (patterns(userOverride?.dropNames) case final names when names.isNotEmpty) 'drop-names': names,
      if (userOverride?.keepProtocols case final protocols? when protocols.isNotEmpty) 'keep-protocols': protocols,
      if (userOverride?.dropProtocols case final protocols? when protocols.isNotEmpty) 'drop-protocols': protocols,
      if (userOverride?.keepCountries case final countries? when countries.isNotEmpty) 'keep-countries': countries,
      if (userOverride?.dropCountries case final countries? when countries.isNotEmpty) 'drop-countries': countries,
      if (userOverride?.dropInsecure ?? false) 'drop-insecure': true,
      if (userOverride?.dropDuplicates ?? false) 'drop-duplicates': true,
    };
  }

  static const allowedProfileHeaders = [
    'profile-title',
    'content-disposition',
    'subscription-userinfo',
    'profile-update-interval',
    'support-url',
    'profile-web-page-url',
    'ipinfo-url',
    'connection-test-url',
    'extra-security',
    'fragment',
    'keep-top',
    'block-quic',
    'serverless',
  ];

  /// The app's user agent, sent when no settings were given.
  final String _userAgent;

  /// Every download is made in the core.
  final CoreFetch _coreFetch;
  final SubscriptionIdentityReader? _identity;

  ProfileParser({required String userAgent, required CoreFetch coreFetch, SubscriptionIdentityReader? identity})
    : _userAgent = userAgent,
      _coreFetch = coreFetch,
      _identity = identity;

  /// The app's user agent and no headers when no settings were given.
  Future<SubscriptionIdentity> _readIdentity() async =>
      await _identity?.call() ?? SubscriptionIdentity(userAgent: _userAgent);
  TaskEither<ProfileFailure, ProfileEntriesCompanion> addLocal({
    required String id,
    required String content,
    required String tempFilePath,
    required UserOverride? userOverride,
  }) {
    return TaskEither.fromEither(populateHeaders(content: content)).flatMap(
      (populatedHeaders) => _expandLinksInFile(tempFilePath, null).flatMap(
        (_) => TaskEither.fromEither(
          parse(
            tempFilePath: tempFilePath,
            profile: ProfileEntity.local(
              id: id,
              active: true,
              name: '',
              lastUpdate: DateTime.now(),
              userOverride: userOverride,
              populatedHeaders: populatedHeaders,
            ),
          ).flatMap((profEntity) => Either.tryCatch(() => profEntity.toInsertEntry(), ProfileFailure.unexpected)),
        ),
      ),
    );
  }

  TaskEither<ProfileFailure, ProfileEntriesCompanion> addRemote({
    required String id,
    required String url,
    required String tempFilePath,
    required UserOverride? userOverride,
    CancelToken? cancelToken,
    DownloadRetryCallback? onRetry,
    ReceivedCallback? onReceived,
  }) => _downloadProfile(url, tempFilePath, cancelToken, onRetry).flatMap(
    (remoteHeaders) =>
        TaskEither.fromEither(
          populateHeaders(content: _received(tempFilePath, remoteHeaders, onReceived), remoteHeaders: remoteHeaders),
        ).flatMap(
          (populatedHeaders) => _expandLinksInFile(tempFilePath, cancelToken).flatMap(
            (_) => TaskEither.fromEither(
              parse(
                tempFilePath: tempFilePath,
                profile: ProfileEntity.remote(
                  id: id,
                  active: true,
                  name: '',
                  url: url,
                  lastUpdate: DateTime.now(),
                  userOverride: userOverride,
                  populatedHeaders: populatedHeaders,
                ),
              ).flatMap((profEntity) => Either.tryCatch(() => profEntity.toInsertEntry(), ProfileFailure.unexpected)),
            ),
          ),
        ),
  );

  TaskEither<ProfileFailure, ProfileEntriesCompanion> updateRemote({
    required RemoteProfileEntity rp,
    required String tempFilePath,
    CancelToken? cancelToken,
    DownloadRetryCallback? onRetry,
    ReceivedCallback? onReceived,
  }) => _downloadProfile(rp.url, tempFilePath, cancelToken, onRetry).flatMap(
    (remoteHeaders) =>
        TaskEither.fromEither(
          populateHeaders(content: _received(tempFilePath, remoteHeaders, onReceived), remoteHeaders: remoteHeaders),
        ).flatMap(
          (populatedHeaders) => _expandLinksInFile(tempFilePath, cancelToken).flatMap(
            (_) => TaskEither.fromEither(
              parse(
                tempFilePath: tempFilePath,
                profile: rp.copyWith(populatedHeaders: populatedHeaders),
              ).flatMap((profEntity) => Either.tryCatch(() => profEntity.toUpdateEntry(), ProfileFailure.unexpected)),
            ),
          ),
        ),
  );

  /// The downloaded body as text; [onReceived] is told the body and [headers] as they came, before
  /// the links in the body are expanded in the same file.
  static String _received(String tempFilePath, Map<String, dynamic> headers, ReceivedCallback? onReceived) {
    final body = File(tempFilePath).readAsBytesSync();
    onReceived?.call(ReceivedSubscription(body: body, headers: Map.of(headers)));
    return utf8.decode(body, allowMalformed: true);
  }

  Either<ProfileFailure, ProfileEntriesCompanion> offlineUpdate({
    required ProfileEntity profile,
    required String tempFilePath,
  }) => profile
      .map(
        remote: (rp) => parse(profile: rp, tempFilePath: tempFilePath),
        local: (lp) => parse(tempFilePath: tempFilePath, profile: lp),
      )
      .flatMap((profEntity) => Either.tryCatch(() => profEntity.toUpdateEntry(), ProfileFailure.unexpected));

  /// The attempts at a download whose failure may pass, such as a timeout; one that will not, such as a
  /// 404, is not tried again.
  /// The detail of a download that failed because the core could not be asked, which says nothing about the link.
  static const coreUnavailable = 'core: unavailable';

  static const downloadAttempts = 2;
  static const _retryDelay = Duration(seconds: 1);

  /// Downloads the subscription, trying again once after a failure that may pass; [onRetry] is told
  /// before the next attempt, for the user to see why it takes longer.
  TaskEither<ProfileFailure, Map<String, dynamic>> _downloadProfile(
    String url,
    String tempFilePath,
    CancelToken? cancelToken,
    DownloadRetryCallback? onRetry,
  ) => TaskEither.tryCatch(() async {
    final token = cancelToken ?? CancelToken();
    for (var attempt = 1; ; attempt++) {
      try {
        return await _downloadOnce(url, tempFilePath, token);
      } on ProfileDownloadFailure catch (failure) {
        if (attempt >= downloadAttempts || !failure.problem.mayPass) rethrow;
        onRetry?.call(failure, attempt + 1, downloadAttempts);
        await Future.any([Future<void>.delayed(_retryDelay), token.whenCancel]);
        if (token.isCancelled) throw _cancelled;
      }
    }
  }, (err, st) => err is ProfileFailure ? err : ProfileFailure.unexpected(err, st));

  static const _cancelled = ProfileFailure.cancelByUser('HTTP request for getting profile content canceled by user.');

  /// One attempt: downloads the subscription in the core, with the TLS handshake of Chrome, which
  /// some networks let through when they drop other clients, and again with the ClientHello
  /// fragmented, or from a mirror for a file on GitHub, when the direct download gets no answer.
  /// A failure says why, with what the core met as its detail.
  Future<Map<String, dynamic>> _downloadOnce(String url, String tempFilePath, CancelToken token) async {
    final link = url.trim();
    final identity = await _readIdentity();
    final FetchUrlResponse rs;
    try {
      rs = await _coreFetch(link, identity, cancel: token.whenCancel.then((_) {}));
    } catch (err) {
      if (token.isCancelled) throw _cancelled;
      // the core could not be asked: this says nothing about the server
      loggy.warning('core download of the profile failed: $err');
      throw const ProfileFailure.download(DownloadProblem.unknown, detail: ProfileParser.coreUnavailable);
    }
    if (token.isCancelled) throw _cancelled;
    if (DownloadProblem.ofCore(rs) case final problem?) {
      final hasStatus = rs.error == FetchUrlError.FETCH_URL_ERROR_NONE;
      final detail = 'core: ${hasStatus ? 'HTTP ${rs.statusCode}' : rs.errorDetail}';
      loggy.warning('profile download failed: ${problem.name}; $detail');
      throw ProfileFailure.download(problem, statusCode: hasStatus ? rs.statusCode : null, detail: detail);
    }
    if (rs.via.isNotEmpty && rs.via != 'direct') loggy.info('profile downloaded ${rs.via}');
    await File(tempFilePath).writeAsBytes(rs.body, flush: true);
    return _flattenHeaders({
      for (final header in rs.headers)
        header.name: [
          for (final h in rs.headers)
            if (h.name == header.name) h.value,
        ],
    });
  }

  /// A header with one value as a string, with more as a list.
  static Map<String, dynamic> _flattenHeaders(Map<String, List<String>> headers) =>
      headers.map((key, value) => MapEntry(key, value.length == 1 ? value.first : value));

  /// Replaces every subscription link line in [text] with the content it points to.
  ///
  /// Returns [text] unchanged when no line is a link.
  Future<String> expandLinks(String text, CancelToken cancelToken) async {
    final lines = text.split('\n');
    if (!lines.any(_isSubscriptionLink)) return text;

    final results = List<String?>.filled(lines.length, null);
    int index = 0;
    // the links in a subscription are subscriptions too, of the same provider or another
    final identity = await _readIdentity();

    Future<void> worker() async {
      while (true) {
        if (cancelToken.isCancelled) return;

        final currentIndex = index++;
        if (currentIndex >= lines.length) return;

        final line = lines[currentIndex];
        if (!_isSubscriptionLink(line)) {
          results[currentIndex] = line;
          continue;
        }

        try {
          final link = line.trim();
          final response = await _coreFetch(link, identity, cancel: cancelToken.whenCancel.then((_) {}));
          if (cancelToken.isCancelled) return;
          if (DownloadProblem.ofCore(response) case final problem?) throw StateError(problem.name);
          results[currentIndex] = utf8.decode(response.body, allowMalformed: true).trim();
        } catch (err) {
          if (cancelToken.isCancelled) return;
          // the full url carries the user's token, so only the host is logged
          loggy.warning(
            'dropped an inner subscription link that failed to download: ${Uri.tryParse(line.trim())?.host}',
          );
          results[currentIndex] = '';
        }
      }
    }

    // 4 downloads at a time
    await Future.wait(List.generate(4, (_) => worker()));
    if (cancelToken.isCancelled) {
      throw const ProfileFailure.cancelByUser('HTTP request for getting an inner subscription link canceled by user.');
    }
    return results.join('\n');
  }

  /// An http(s) line is a subscription link only when its URL has a path. HTTP proxy links have none: the core reads
  /// their options from the query.
  static bool _isSubscriptionLink(String line) {
    final link = line.trim();
    if (!link.startsWith('http://') && !link.startsWith('https://')) return false;
    final path = Uri.tryParse(link)?.path ?? '';
    return path.isNotEmpty && path != '/';
  }

  /// Expands the links in the temp file and writes the file once, only if the text changed.
  TaskEither<ProfileFailure, Unit> _expandLinksInFile(String tempFilePath, CancelToken? cancelToken) =>
      TaskEither.tryCatch(() async {
        final file = File(tempFilePath);
        final text = safeDecodeBase64((await file.readAsString()).trim());
        final expanded = await expandLinks(text, cancelToken ?? CancelToken());
        if (expanded != text) await file.writeAsString(expanded);
        return unit;
      }, (err, st) => err is ProfileFailure ? err : ProfileFailure.unexpected(err, st));

  static Either<ProfileFailure, Map<String, dynamic>> populateHeaders({
    required String content,
    Map<String, dynamic>? remoteHeaders,
  }) => Either.tryCatch(() {
    final contentHeaders = _parseHeadersFromContent(content);
    return _mergeAndValidateHeaders(contentHeaders, remoteHeaders ?? {});
  }, ProfileFailure.unexpected);

  static Map<String, dynamic> _mergeAndValidateHeaders(
    Map<String, dynamic> contentHeaders,
    Map<String, dynamic> remoteHeaders,
  ) {
    // header names are case-insensitive: a server (or the core relaying it) may send
    // `Profile-Title` where the body writes `#profile-title:`, and both are the same header
    final remote = <String, dynamic>{};
    for (final entry in remoteHeaders.entries) {
      remote.putIfAbsent(entry.key.toLowerCase(), () => entry.value);
    }
    for (final entry in contentHeaders.entries) {
      // a blank remote value says nothing: the body's own header still counts
      if (_headerValue(remote[entry.key]) == null) {
        remote[entry.key] = entry.value;
      }
    }
    final headers = <String, dynamic>{};
    for (final entry in remote.entries) {
      if (!allowedProfileHeaders.contains(entry.key)) continue;
      if (_headerValue(entry.value) case final value?) {
        headers[entry.key] = value;
      }
    }
    return headers;
  }

  /// A header's value as one string: the first of a repeated header's values that says
  /// something, null when there is none. Anything that is not a string is kept as it is.
  static Object? _headerValue(Object? value) {
    if (value is List) {
      for (final item in value) {
        if (_headerValue(item) case final found?) return found;
      }
      return null;
    }
    if (value == null || (value is String && value.trim().isEmpty)) return null;
    return value;
  }

  static Map<String, dynamic> _parseHeadersFromContent(String content) {
    final headers = <String, dynamic>{};
    // a body saved on Windows may open with a byte order mark, and blank lines before the
    // headers are not headers: neither may hide the `#key: value` lines at the top
    final content_ = safeDecodeBase64(content).replaceFirst('\uFEFF', '');
    var processed = 0;
    for (final rawLine in content_.split("\n")) {
      if (processed >= 10) break;
      final line = rawLine.trimLeft();
      if (line.isEmpty) continue;
      processed++;
      if (line.startsWith("#") || line.startsWith("//")) {
        final index = line.indexOf(':');
        if (index == -1) continue;
        final key = line.substring(0, index).replaceFirst(RegExp("^#|//"), "").trim().toLowerCase();
        final value = line.substring(index + 1).trim();
        headers[key] = value;
      }
    }
    return headers;
  }

  /// Parse a `subscription-userinfo` header, e.g.
  /// `upload=0; download=1024; total=10240; expire=1704054600`.
  ///
  /// Tolerant of real-world noise: a segment without a `key=value` pair (a
  /// stray `;;`, a trailing `;`, or a malformed token) is skipped instead of
  /// throwing and failing the whole profile parse. Values may be decimals and
  /// are truncated to int. `upload` and `download` are required; a missing,
  /// `0` or unreadable `total`/`expire` is treated as "unlimited", and so is an
  /// `expire` past [infiniteTimeThreshold] or below [minimumExpireTimestamp].
  static SubscriptionInfo? _parseSubscriptionInfo(String subInfoStr) {
    final map = <String, int?>{};
    for (final segment in subInfoStr.split(';')) {
      final parts = segment.split('=');
      if (parts.length < 2) continue;
      final key = parts.first.trim();
      if (key.isEmpty) continue;
      // NaN, infinity and negatives count as unreadable: toInt() throws on the first two.
      final value = num.tryParse(parts[1].trim());
      map[key] = (value == null || !value.isFinite || value < 0) ? null : value.toInt();
    }
    if (map case {"upload": final upload?, "download": final download?}) {
      final total = map["total"];
      var expire = map["expire"];
      final total1 = (total == null || total == 0) ? infiniteTrafficThreshold + 1 : total;
      // An expiry past the threshold is no expiry; it may also be beyond what DateTime holds.
      // One below [minimumExpireTimestamp] is no instant either (e.g. a duration such as `expire=7`):
      // it is unknown, like an unreadable value, not a 1970 date that would show "Expired".
      expire = (expire != null && expire >= minimumExpireTimestamp && expire <= infiniteTimeThreshold)
          ? expire
          : infiniteTimeThreshold;
      return SubscriptionInfo(
        upload: upload,
        download: download,
        total: total1,
        expire: DateTime.fromMillisecondsSinceEpoch(expire * 1000),
      );
    }
    return null;
  }

  /// Extract a filename from a `content-disposition` header.
  ///
  /// Prefers the RFC 5987 extended form `filename*=UTF-8''<percent-encoded>`,
  /// which is how servers send non-ASCII names (Persian, Chinese, emoji …),
  /// and falls back to the plain quoted form `filename="name.txt"`. Returns ''
  /// when neither is present or the extended value can't be decoded.
  @visibleForTesting
  static String filenameFromContentDisposition(String header) {
    // filename*=charset'lang'<percent-encoded-value>; charset'lang' is optional here to
    // also accept servers that omit it (filename*=%D9%BE...).
    if (RegExp(r"filename\*\s*=\s*(?:[^']*'[^']*')?([^;]+)", caseSensitive: false).firstMatch(header) case final m?) {
      final raw = m.group(1)?.trim() ?? '';
      if (raw.isNotEmpty) {
        try {
          return Uri.decodeComponent(raw);
        } catch (_) {
          // Malformed percent-encoding → fall back to the quoted form below.
        }
      }
    }
    if (RegExp(r'filename\s*=\s*"([^"]*)"', caseSensitive: false).firstMatch(header) case final m?) {
      return m.group(1) ?? '';
    }
    // the plain token form many servers send: filename=MyProfile.txt
    if (RegExp(r'filename\s*=\s*([^;\s]+)', caseSensitive: false).firstMatch(header) case final m?) {
      return m.group(1) ?? '';
    }
    return '';
  }

  /// Decode the value of a `profile-title: base64:<value>` header.
  ///
  /// Accepts the value without `=` padding, which some servers send. Returns ''
  /// when it is not valid base64 or not UTF-8, so the name falls through to the
  /// next source instead of failing the whole profile parse.
  @visibleForTesting
  static String decodeBase64Title(String value) {
    try {
      return utf8.decode(base64.decode(base64.normalize(value.trim()))).trim();
    } on FormatException {
      return '';
    }
  }

  @visibleForTesting
  static Either<ProfileFailure, ProfileEntity> parse({required String tempFilePath, required ProfileEntity profile}) =>
      Either.tryCatch(() {
        final headers = Map<String, dynamic>.from(profile.populatedHeaders ?? {});
        var name = '';
        if (profile.userOverride?.name case final String oName when oName.isNotBlank) {
          name = oName;
        }

        if (headers['profile-title'] case final String titleHeader when name.isBlank) {
          if (titleHeader.startsWith("base64:")) {
            name = decodeBase64Title(titleHeader.replaceFirst("base64:", ""));
          } else {
            name = titleHeader.trim();
          }
        }
        if (headers['content-disposition'] case final String contentDispositionHeader when name.isBlank) {
          name = filenameFromContentDisposition(contentDispositionHeader);
        }
        if (profile case RemoteProfileEntity(:final url) when !isEncryptedLink(url)) {
          final uri = Uri.parse(url);
          if (uri.fragment case final fragment when name.isBlank && fragment.isNotEmpty) {
            // the fragment as the user wrote it, not percent-encoded (My%20VPN)
            name = Uri.decodeComponent(fragment);
          }
          // the last part of the path alone: the query may carry the subscription's token, and
          // the user name and password before the host are not shown as the name either
          if (name.isBlank) {
            final part = uri.pathSegments.where((segment) => segment.isNotEmpty).lastOrNull ?? '';
            final pattern = RegExp(r"\.(json|yaml|yml|txt)$");
            name = part.replaceFirst(pattern, "");
          }
        }
        if (name.isBlank) {
          switch (profile) {
            case RemoteProfileEntity():
              name = "Remote Profile";

            case LocalProfileEntity():
              // The editor saves generated JSON, so the original link fragment
              // is no longer available. Keep the profile name independently of
              // outbound tags unless an override or header supplies a new name.
              name = profile.name.isNotBlank ? profile.name : protocol(File(tempFilePath).readAsStringSync());
          }
        }

        final isAutoUpdateDisable = profile.userOverride?.isAutoUpdateDisable ?? false;
        ProfileOptions? options;
        if (profile.userOverride?.updateInterval case final int updateInterval
            when updateInterval > 0 && !isAutoUpdateDisable) {
          options = ProfileOptions(updateInterval: Duration(hours: updateInterval));
        }
        if (headers['profile-update-interval'] case final String updateIntervalStr
            when options == null && !isAutoUpdateDisable) {
          // Convention: a positive integer number of hours. Ignore anything else
          // (a decimal, garbage, or <= 0) instead of failing the whole parse. At most a year: a
          // larger number overflowed the Duration into a wrong, even negative, interval.
          if (int.tryParse(updateIntervalStr.trim()) case final hours? when hours > 0) {
            options = ProfileOptions(updateInterval: Duration(hours: hours.clamp(1, maxUpdateIntervalHours)));
          }
        }

        SubscriptionInfo? subInfo;
        if (headers['subscription-userinfo'] case final String subInfoStr) {
          subInfo = _parseSubscriptionInfo(subInfoStr);
        }

        // Standalone headers: valid with or without `subscription-userinfo`.
        String? webPageUrl;
        if (headers['profile-web-page-url'] case final String profileWebPageUrl when isUrl(profileWebPageUrl)) {
          webPageUrl = profileWebPageUrl;
        }
        String? supportUrl;
        if (headers['support-url'] case final String profileSupportUrl when isUrl(profileSupportUrl)) {
          supportUrl = profileSupportUrl;
        }
        // `ipinfo-url` stays in populatedHeaders only (not a dedicated column).

        return profile.map(
          remote: (rp) => rp.copyWith(
            name: name,
            lastUpdate: DateTime.now(),
            options: options,
            subInfo: subInfo,
            webPageUrl: webPageUrl,
            supportUrl: supportUrl,
          ),
          local: (lp) => lp.copyWith(name: name, lastUpdate: DateTime.now()),
        );
      }, ProfileFailure.unexpected);

  static String protocol(String content) {
    if (content.contains("[Interface]")) {
      return ProxyType.wireguard.label;
    }
    // a .ovpn file: its certificate inline (or the server's pinned, peer-fingerprint), and the server it connects to
    if ((content.contains('<ca>') || content.contains('peer-fingerprint')) && RegExp(r'^\s*remote\s', multiLine: true).hasMatch(content)) {
      return 'OpenVPN';
    }
    final lines = content.split('\n');
    String? name;
    for (final line in lines) {
      final uri = Uri.tryParse(line);
      if (uri == null) continue;
      final fragment = uri.hasFragment ? Uri.decodeComponent(uri.fragment.split(" -> ")[0]) : null;
      name ??= switch (uri.scheme) {
        'ss' => fragment ?? ProxyType.shadowsocks.label,
        'ssconf' => fragment ?? ProxyType.shadowsocks.label,
        'vmess' => ProxyType.vmess.label,
        'vless' => fragment ?? ProxyType.vless.label,
        'trojan' => fragment ?? ProxyType.trojan.label,
        'tuic' => fragment ?? ProxyType.tuic.label,
        'juicity' => fragment ?? ProxyType.juicity.label,
        'sq' || 'shadowquic' => fragment ?? ProxyType.shadowquic.label,
        'hy2' || 'hysteria2' => fragment ?? ProxyType.hysteria2.label,
        'hy' || 'hysteria' => fragment ?? ProxyType.hysteria.label,
        'ssh' => fragment ?? ProxyType.ssh.label,
        'wg' => fragment ?? ProxyType.wireguard.label,
        'awg' => fragment ?? ProxyType.awg.label,
        'shadowtls' => fragment ?? ProxyType.shadowtls.label,
        'mieru' => fragment ?? ProxyType.mieru.label,
        'warp' => fragment ?? ProxyType.warp.label,
        'ovpn' => fragment ?? 'OpenVPN',
        // any other link (psiphon://, anytls://, naive+https://, ...): its name, else its scheme
        final scheme when scheme.isNotEmpty && line.trimLeft().startsWith('$scheme://') =>
          fragment ?? _schemeLabel(scheme),
        _ => null,
      };
    }
    return name ?? ProxyType.unknown.label;
  }

  /// Display label for a link scheme: the matching [ProxyType] label (naive+https -> Naive),
  /// otherwise the capitalized scheme (psiphon -> Psiphon).
  static String _schemeLabel(String scheme) {
    final base = scheme.split('+').first;
    final type = ProxyType.fromJson(base);
    if (type != ProxyType.unknown) return type.label;
    return base[0].toUpperCase() + base.substring(1);
  }

  static String profileOverrideHelper({required ProfileEntriesCompanion profile}) {
    return ProfileParser.profileOverride(
      populatedHeaders: decodeProfileHeaders(profile.populatedHeaders.value),
      userOverride: decodeUserOverride(profile.userOverride.value),
    );
  }

  /// Resolve an `extra-security` value to a chain mode.
  ///
  /// Strict on purpose: the value must equal a documented mode key exactly, or
  /// it is ignored. `profile` is not accepted — chaining to another profile is a
  /// user choice, not something a subscription may impose.
  @visibleForTesting
  static ChainMode? extraSecurityMode(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    for (final mode in ChainMode.values) {
      if (mode.isProfile()) continue;
      // a subscription calls it "warp"; the core's key for it is "warp_auto"
      if (mode.key == trimmed || (mode.isWarp() && trimmed == 'warp')) return mode;
    }
    return null;
  }

  /// How many proxies run, the fastest, when neither the user nor the subscription says.
  static const keepTopDefault = 5;

  /// A `keep-top` header: how many proxies to keep running, or -1 for all. Anything else is no
  /// header at all.
  static int? keepTopHeader(String? value) {
    final keepTop = int.tryParse(value?.trim() ?? '');
    if (keepTop == null || (keepTop < 1 && keepTop != -1)) return null;
    return keepTop;
  }

  /// A `block-quic` header: `false`, `0` or `off` turns blocking off for the subscription's servers
  /// (some need QUIC through the proxy). Anything else is no header at all: whether it is on is the
  /// user's choice.
  @visibleForTesting
  static bool blockQuicOffHeader(String? value) => switch (value?.trim().toLowerCase()) {
    'false' || '0' || 'off' => true,
    _ => false,
  };

  /// A `connection-test-url` header: an absolute http(s) URL, trimmed; anything else is no header.
  @visibleForTesting
  static String? connectionTestUrlHeader(String? value) {
    final url = Uri.tryParse(value?.trim() ?? '');
    if (url == null || !(url.isScheme('http') || url.isScheme('https')) || url.host.isEmpty) return null;
    return url.toString();
  }

  /// A `serverless` header: only `true` or `1` marks the profile as serverless only (its proxies connect
  /// straight to the sites, with no server between). Anything else is no header at all.
  static bool serverlessHeader(Object? value) => switch (value?.toString().trim().toLowerCase()) {
    'true' || '1' => true,
    _ => false,
  };

  /// Whether [stored], the config the core stored for a profile, is serverless only: it has proxies, every one
  /// a direct outbound, and at least one hides its traffic from the filter (a finalmask or a TLS fragment).
  /// A plain direct connection alone is not serverless; a WireGuard or WARP endpoint is a server. Null when
  /// the config can not be read as sing-box JSON (an encrypted one).
  @visibleForTesting
  static bool? isServerlessConfig(String stored) {
    Object? decoded;
    try {
      decoded = jsonDecode(stored);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    final outbounds = decoded['outbounds'];
    if (outbounds is! List<dynamic>) return null;
    if (decoded['endpoints'] case final List<dynamic> endpoints when endpoints.isNotEmpty) return false;
    var masked = false;
    for (final outbound in outbounds) {
      if (outbound is! Map<String, dynamic> || outbound['type'] != 'direct') return false;
      final finalMask = outbound['finalmask'];
      final fragment = outbound['tls_fragment'];
      if ((finalMask is Map && finalMask.isNotEmpty) || (fragment is Map && fragment['enabled'] == true)) {
        masked = true;
      }
    }
    return masked;
  }

  /// [entry] with its `serverless` header: true when [stored], the config the core stored for it, is
  /// serverless only, removed when it is not. The subscription's own `serverless` header counts only for a
  /// config that can not be read (an encrypted one). The profile list shows a small mark for it. An entry
  /// that does not set its headers is left as it is.
  static ProfileEntriesCompanion withServerless(ProfileEntriesCompanion entry, String stored) {
    if (!entry.populatedHeaders.present) return entry;
    final headers = Map<String, dynamic>.from(decodeProfileHeaders(entry.populatedHeaders.value) ?? {});
    if (isServerlessConfig(stored) ?? serverlessHeader(headers['serverless'])) {
      headers['serverless'] = true;
    } else {
      headers.remove('serverless');
    }
    return entry.copyWith(populatedHeaders: Value(jsonEncode(headers)));
  }

  /// Build the `tls-tricks` map from a subscription `fragment` header.
  ///
  /// Mirrors the per-proxy `fragment` parameter, which needs a full triplet —
  /// `size,sleep,method` or `tlshello,size,sleep`. Anything shorter, or a size
  /// or sleep that isn't a valid range, is incomplete and turns fragmentation
  /// off entirely rather than enabling it with half the values. Returns null
  /// when the header can't be used. As in a proxy link, only the ClientHello is
  /// fragmented, whatever packets the user chose for their own setting.
  @visibleForTesting
  static Map<String, dynamic>? fragmentTricks(String? value) {
    if (value == null) return null;
    final parts = value.split(',').map((e) => e.trim()).toList();
    if (parts.length < 3) return null;
    final leadingMethod = parts.first.toLowerCase() == 'tlshello';
    final size = leadingMethod ? parts[1] : parts[0];
    final sleep = leadingMethod ? parts[2] : parts[1];
    if (OptionalRange.tryParse(size) == null || OptionalRange.tryParse(sleep) == null) return null;
    return {
      'enable-fragment': true,
      'fragment-packets': 'tlshello',
      'fragment-size': size,
      'fragment-sleep': sleep,
    };
  }

  /// The extra security mode a profile asks for: the one it was added with
  /// ([UserOverride.extraSecurity]), else the subscription's `extra-security` header; null for none.
  static ChainMode? askedExtraSecurity({
    required Map<String, dynamic>? populatedHeaders,
    required UserOverride? userOverride,
  }) =>
      extraSecurityMode(userOverride?.extraSecurity) ??
      extraSecurityMode(populatedHeaders?['extra-security']?.toString());

  static String profileOverride({
    required Map<String, dynamic>? populatedHeaders,
    required UserOverride? userOverride,
  }) {
    final headers = Map<String, dynamic>.from(populatedHeaders ?? {});

    // Consume the raw subscription inputs; the output config uses structured
    // keys, so these string values must not leak through unchanged.
    final fragmentInput = headers.remove('fragment')?.toString();
    headers.remove('extra-security');
    headers.remove('unblocker');
    final keepTopInput = headers.remove('keep-top')?.toString();
    final blockQuicInput = headers.remove('block-quic')?.toString();
    // the user's choices only, never a subscription's
    headers.remove('keep-top-max');
    headers.remove('keep-top-quick');
    headers.remove('keep-top-first-found');
    headers.remove('keep-top-countries');
    headers.remove('keep-top-same-country');
    headers.remove('keep-top-protocols');
    headers.remove('keep-top-transports');
    headers.remove('keep-top-security');
    headers.remove('keep-top-max-ping');
    headers.remove('keep-top-pinned');
    filterKeys.forEach(headers.remove);

    // chain-status: what the user chose for the profile wins, with the hop from the settings, or from
    // the profile they picked for it.
    // Otherwise extra-security: exactly one documented mode. The app's own setting takes
    // precedence over the subscription; an unrecognised value is ignored.
    if (userOverride?.chain case final chain?) {
      headers['chain-status'] = chain.key;
      if (userOverride?.chainProfileId case final id? when !chain.isOff()) {
        headers[chain.isUnblocker() ? 'unblocker' : 'extra-security'] = {
          'mode': ChainMode.profile.key,
          'profile': {'id': id},
        };
      }
    } else if (askedExtraSecurity(populatedHeaders: populatedHeaders, userOverride: userOverride) case final mode?) {
      headers['chain-status'] = ChainStatus.extraSecurity.key;
      headers['extra-security'] = {'mode': mode.key};
    }

    // fragment: the app's own setting wins and enables fragmentation with the
    // user's configured size/sleep. Otherwise the subscription header is read
    // exactly like a proxy link's `fragment` parameter — a complete triplet or
    // nothing at all.
    if (userOverride?.enableFragment == true) {
      headers['tls-tricks'] = {'enable-fragment': true};
    } else if (fragmentTricks(fragmentInput) case final tricks?) {
      headers['tls-tricks'] = tricks;
    }

    // block-quic: the subscription can only turn it off (ConfigOptionRepository.keepOwnBlockQuic)
    if (blockQuicOffHeader(blockQuicInput)) {
      headers['block-quic'] = false;
    }

    // connection-test-url: the subscription can name the URL its proxies are tested with, e.g. a
    // site that is blocked, so a profile that only reaches some sites does not test as working.
    // Only an http(s) URL is kept.
    if (connectionTestUrlHeader(headers.remove('connection-test-url')?.toString()) case final url?) {
      headers['connection-test-url'] = url;
    }

    // keep-top: the user's choice, else the subscription's, else the fastest few; -1 runs every proxy
    headers['keep-top'] = userOverride?.keepTop ?? keepTopHeader(keepTopInput) ?? keepTopDefault;
    // keep-top-max: of the working ones (keep-top -2), no more than this many run
    if (userOverride?.keepTopMax case final most? when most > 0) {
      headers['keep-top-max'] = most;
    }
    // keep-top-quick: picks the fastest without testing every proxy, unless the user turned it off
    if (userOverride?.keepTopQuick ?? true) {
      headers['keep-top-quick'] = true;
    }
    // keep-top-first-found: the pick ends once keep-top proxies answer, if the user turned it on
    if (userOverride?.keepTopFirstFound ?? false) {
      headers['keep-top-first-found'] = true;
    }
    // keep-top-countries: only proxies of these countries are kept
    if (userOverride?.keepTopCountries case final countries? when countries.isNotEmpty) {
      headers['keep-top-countries'] = countries;
    }
    // keep-top-same-country: only proxies whose server is in the country of their exit are kept
    if (userOverride?.keepTopSameCountry ?? false) {
      headers['keep-top-same-country'] = true;
    }
    // keep-top-protocols, keep-top-transports: only proxies of these protocols and transports run
    if (userOverride?.keepTopProtocols case final protocols? when protocols.isNotEmpty) {
      headers['keep-top-protocols'] = protocols;
    }
    if (userOverride?.keepTopTransports case final transports? when transports.isNotEmpty) {
      headers['keep-top-transports'] = transports;
    }
    // keep-top-security: only proxies of this security run (reality, tls, none)
    if (userOverride?.keepTopSecurity case final security? when security.isNotEmpty) {
      headers['keep-top-security'] = security;
    }
    // keep-top-max-ping: keep top keeps only the proxies that answer within it, the slower ones rest
    if (userOverride?.keepTopMaxPing case final ping? when ping > 0) {
      headers['keep-top-max-ping'] = ping;
    }
    // keep-top-pinned: the proxies the user keeps loaded, beside the fastest
    if (userOverride?.keepTopPinned case final pinned? when pinned.isNotEmpty) {
      headers['keep-top-pinned'] = pinned;
    }
    // keep-tags: the proxies the user chose run, and only them, while any is still in the profile
    if (userOverride?.keepTags case final tags? when tags.isNotEmpty) {
      headers['keep-tags'] = tags;
    }
    // the profile's filter, the user's alone: which proxies run, each time the config is built
    headers.addAll(filterOverride(userOverride));

    headers.removeWhere(
      (key, value) => !allowedOverrideConfigs.contains(key) || value == null || value.toString().isEmpty,
    );

    final profileOverrideStr = jsonEncode({for (final key in headers.keys) key: headers[key]});
    return profileOverrideStr;
  }

  static Map<String, dynamic> applyProfileOverride(Map<String, dynamic> main, String? profileOverride) {
    if (profileOverride == null) return main;
    if (profileOverride.contains("{")) {
      final profileOverrideMap = jsonDecode(profileOverride) as Map<String, dynamic>;
      return _mergeJson(main, profileOverrideMap);
    } else {
      return main;
    }
  }

  static Map<String, dynamic> _mergeJson(Map<String, dynamic> main, Map<String, dynamic> override) {
    override.forEach((key, value) {
      if (main.containsKey(key)) {
        if (main[key] is Map<String, dynamic> && value is Map<String, dynamic>) {
          main[key] = _mergeJson(main[key] as Map<String, dynamic>, value);
        } else {
          main[key] = value;
        }
      } else {
        main[key] = value;
      }
    });
    return main;
  }
}
