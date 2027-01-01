import 'package:hiddify/core/http_client/http_client_provider.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// No way the core tried reached a file the app keeps on GitHub (directly, jsDelivr, the user's
/// GitHub proxy): GitHub is blocked here, and connecting to a proxy is the way left.
class GithubUnreachable implements Exception {
  const GithubUnreachable(this.detail);

  /// every way tried and why it failed, for the log
  final String detail;

  @override
  String toString() => 'GitHub unreachable: $detail';
}

/// Downloads [url], a file or an API answer of GitHub the app itself needs (free profiles, app
/// lists, releases), in the core, which sees it is on GitHub: directly, then from jsDelivr with a
/// fragmented TLS ClientHello, then through the user's GitHub proxy. A 2xx or a 404 is a response; [GithubUnreachable] when no
/// way gave a real answer. With [httpsMirrorOnly] a GitHub proxy with an http address is not used.
Future<FetchUrlResponse> fetchFromGithub(Ref ref, String url, {
  Duration timeout = const Duration(seconds: 45),
  bool httpsMirrorOnly = false,
}) async {
  final response = await ref
      .read(hiddifyCoreServiceProvider)
      .fetchUrl(
        url,
        userAgent: ref.read(httpClientProvider).userAgent,
        timeout: timeout,
        httpsMirrorOnly: httpsMirrorOnly,
      );
  final code = response.statusCode;
  // the same answers the core falls back on: no answer, a filter's or the rate limit's refusal, a server error
  if (response.error != FetchUrlError.FETCH_URL_ERROR_NONE || code == 403 || code == 429 || code == 451 || code >= 500) {
    // the detail lists every way tried, also when the direct answer was a status
    final detail = response.errorDetail.isEmpty ? '' : ': ${response.errorDetail}';
    throw GithubUnreachable(
      response.error == FetchUrlError.FETCH_URL_ERROR_NONE ? 'HTTP $code$detail' : '${response.error.name}$detail',
    );
  }
  return response;
}
