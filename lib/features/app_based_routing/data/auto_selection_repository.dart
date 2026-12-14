import 'dart:convert';

import 'package:hiddify/core/http_client/github_download.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/features/app_based_routing/model/per_app_proxy_mode.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// [unreachable]: GitHub is blocked and no mirror answered; connecting to a proxy is the way left.
enum AutoSelectionResult { success, failure, notFound, unreachable }

abstract interface class AutoSelectionRepository {
  Future<(Set<String>?, AutoSelectionResult)> getByAppProxyMode({required AppProxyMode mode, required Region region});
}

class AutoSelectionRepositoryImpl with AppLogger implements AutoSelectionRepository {
  AutoSelectionRepositoryImpl({required Ref ref}) : _ref = ref;
  final Ref _ref;
  static const _baseUrl = 'https://raw.githubusercontent.com/hiddify/Android-GFW-Apps/refs/heads/master/';

  @override
  Future<(Set<String>?, AutoSelectionResult)> getByAppProxyMode({
    required AppProxyMode mode,
    required Region region,
  }) async {
    try {
      // in the core, which falls back to jsDelivr and the user's GitHub proxy where GitHub is blocked
      final rs = await fetchFromGithub(_ref, _genUrl(mode, region));
      if (rs.statusCode == 200) {
        final list = _parseToListOfString(utf8.decode(rs.body, allowMalformed: true));
        // some regions have an empty file (direct_cn, proxy_ru), which means no list
        if (list.isEmpty) return (null, AutoSelectionResult.notFound);
        return (list, AutoSelectionResult.success);
      }
      if (rs.statusCode == 404) {
        loggy.error("Auto selection region not found. region : ${region.name}");
        return (null, AutoSelectionResult.notFound);
      }
      loggy.error("Auto selection failed. status code : ${rs.statusCode}");
      return (null, AutoSelectionResult.failure);
    } on GithubUnreachable catch (e) {
      loggy.warning("Failed to fetch auto selection: $e");
      return (null, AutoSelectionResult.unreachable);
    } catch (e, st) {
      loggy.error("Failed to fetch auto selection with unexpected error", e, st);
      return (null, AutoSelectionResult.failure);
    }
  }

  String _genUrl(AppProxyMode mode, Region region) => switch (mode) {
    AppProxyMode.include => '${_baseUrl}proxy_${region.name}',
    AppProxyMode.exclude => '${_baseUrl}direct_${region.name}',
  };

  Set<String> _parseToListOfString(String data) =>
      data.split('\n').map((e) => e.trim()).where((element) => element.isNotEmpty).toSet();
}
