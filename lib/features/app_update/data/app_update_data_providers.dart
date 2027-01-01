import 'package:hiddify/core/http_client/github_download.dart';
import 'package:hiddify/features/app_update/data/app_update_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_update_data_providers.g.dart';

@Riverpod(keepAlive: true)
AppUpdateRepository appUpdateRepository(Ref ref) {
  // the releases come from GitHub's API in the core, through the user's GitHub proxy where GitHub is blocked
  return AppUpdateRepositoryImpl(fetch: (url) => fetchFromGithub(ref, url, httpsMirrorOnly: true));
}
