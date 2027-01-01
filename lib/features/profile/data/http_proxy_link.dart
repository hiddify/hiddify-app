import 'package:fpdart/fpdart.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';

/// An `http://` or `https://` link the user adds is a subscription, or an HTTP(S) proxy such as
/// `http://user:pass@host:8080#name`. Both look alike, so the link is downloaded first: a proxy
/// can not be downloaded from, and a link that could not be, or that gave nothing, is then given to the
/// core as a proxy: an http:// link as an HTTP proxy, an https:// one as an HTTP proxy over TLS.
abstract final class HttpProxyLink {
  /// Whether [link] can be an HTTP(S) proxy: http or https with a port, no path, and a query made only
  /// of the options the core reads for a proxy. The core refuses a proxy without a port; a link with a
  /// path, or with any other query (a panel's `?token=…`), is a subscription, whose failure the user
  /// must see.
  static bool mayBeProxy(String link) {
    final trimmed = link.trim();
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.host.isEmpty || !(uri.hasPort || _hasPort(trimmed))) return false;
    if (uri.path.isNotEmpty && uri.path != '/') return false;
    return uri.queryParametersAll.keys.every((key) => _proxyOptions.contains(_normalize(key)));
  }

  /// The query options the core reads from an http(s) proxy link (ray2sing's http.go), normalized as
  /// it does: lower case, without `_` and `-`.
  static const _proxyOptions = {'tls', 'sni', 'insecure', 'allowinsecure', 'path', 'fm'};

  static String _normalize(String key) => key.trim().toLowerCase().replaceAll(RegExp('[_-]'), '');

  /// Whether [link] names a port: [Uri] drops a scheme's default one (`:80`, `:443`), which the core needs.
  static bool _hasPort(String link) {
    final rest = link.substring(link.indexOf('://') + 3);
    final end = rest.indexOf(RegExp('[/?#]'));
    final authority = end < 0 ? rest : rest.substring(0, end);
    return RegExp(r':\d+$').hasMatch(authority.substring(authority.lastIndexOf('@') + 1));
  }

  /// Whether [failure] says that the link may be a proxy: the connection or its secure setup failed, or the
  /// server answered with a status a proxy gives to a plain request (400, 407), or with nothing at all. A
  /// provider's own answer (a web login, 403, 404, 5xx, 429, too large) is a subscription's failure, and so
  /// is a device that is offline or can not resolve the name: the user must see those, not a broken proxy.
  static bool couldNotDownload(ProfileFailure failure) => switch (failure) {
    // the core could not be asked: the link was not tried, so it is no proof of a proxy
    ProfileDownloadFailure(:final detail) when detail == ProfileParser.coreUnavailable => false,
    ProfileDownloadFailure(:final problem) => switch (problem) {
      DownloadProblem.badStatus ||
      DownloadProblem.refused ||
      DownloadProblem.reset ||
      DownloadProblem.tls ||
      DownloadProblem.certificate ||
      DownloadProblem.timeout ||
      DownloadProblem.unknown => true,
      _ => false,
    },
    // the server answered with nothing: a proxy may answer a plain request with an empty 200
    ProfileInvalidConfigFailure(:final received?) => received.kind == ReceivedKind.empty,
    _ => false,
  };

  /// [download] of [link]; when it could not be downloaded and it can be a proxy, [addProxy] adds it
  /// as one. If the core does not take it as a proxy either, the download's failure is what is shown.
  static TaskEither<ProfileFailure, Unit> orAsProxy(
    String link,
    TaskEither<ProfileFailure, Unit> download,
    TaskEither<ProfileFailure, Unit> Function() addProxy,
  ) => TaskEither(() async {
    final result = await download.run();
    final failure = result.getLeft().toNullable();
    if (failure == null || !couldNotDownload(failure) || !mayBeProxy(link)) return result;
    final asProxy = await addProxy().run();
    return asProxy.isRight() ? asProxy : result;
  });
}
