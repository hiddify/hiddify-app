import 'dart:convert';

import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/utils/exception_handler.dart';
import 'package:hiddify/features/app_update/data/github_release_parser.dart';
import 'package:hiddify/features/app_update/model/app_update_failure.dart';
import 'package:hiddify/features/app_update/model/release_order.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:version/version.dart';

abstract interface class AppUpdateRepository {
  TaskEither<AppUpdateFailure, RemoteVersionEntity> getLatestVersion({
    bool includePreReleases = false,
    Release release = Release.general,
  });
}

class AppUpdateRepositoryImpl with ExceptionHandler, InfraLogger implements AppUpdateRepository {
  AppUpdateRepositoryImpl({required this.fetch});

  /// Downloads a URL of GitHub in the core (fetchFromGithub); throws GithubUnreachable when no way
  /// reached it.
  final Future<FetchUrlResponse> Function(String url) fetch;

  @override
  TaskEither<AppUpdateFailure, RemoteVersionEntity> getLatestVersion({
    bool includePreReleases = false,
    Release release = Release.general,
  }) {
    return exceptionHandler(() async {
      if (!release.allowCustomUpdateChecker) {
        throw Exception("custom update checkers are not supported");
      }
      final response = await fetch(Constants.githubReleasesApiUrl);
      if (response.statusCode != 200) {
        loggy.warning("failed to fetch latest version info: HTTP ${response.statusCode}");
        return left(const AppUpdateFailure.unexpected());
      }
      final data = jsonDecode(utf8.decode(response.body));
      if (data is! List) {
        loggy.warning("latest version info is not a list of releases");
        return left(const AppUpdateFailure.unexpected());
      }

      final releases = [
        for (final json in data)
          if (GithubReleaseParser.parse((json as Map).cast<String, dynamic>()) case final parsed?)
            if (includePreReleases || !parsed.preRelease) parsed,
      ];
      if (releases.isEmpty) return left(const AppUpdateFailure.unexpected());
      // the newest by version, not by the order GitHub lists them in
      final latest = releases.reduce((a, b) => _version(b) > _version(a) ? b : a);
      return right(latest);
    }, AppUpdateFailure.unexpected);
  }

  static Version _version(RemoteVersionEntity release) => releaseOrder(release.version, release.suffix);
}
