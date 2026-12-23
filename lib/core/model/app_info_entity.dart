import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hiddify/core/model/environment.dart';

part 'app_info_entity.freezed.dart';

@freezed
abstract class AppInfoEntity with _$AppInfoEntity {
  const AppInfoEntity._();

  const factory AppInfoEntity({
    required String name,
    required String version,

    /// "b1" in the first beta of [version]; empty in its release.
    @Default('') String beta,
    required String buildNumber,
    required Release release,
    required String operatingSystem,
    required String operatingSystemVersion,
    required Environment environment,
  }) = _AppInfoEntity;

  String get userAgent => "HiddifyNext/$version ($operatingSystem) like ClashMeta v2ray sing-box";

  /// The version with its beta: 6.3.0.b1.
  String get fullVersion => beta.isEmpty ? version : "$version.$beta";

  String get presentVersion =>
      environment == Environment.prod || beta.isNotEmpty ? fullVersion : "$version ${environment.name}";

  /// formats app info for sharing
  String format() =>
      '''
$name v$fullVersion ($buildNumber) [${environment.name}]
${release.name} release
$operatingSystem [$operatingSystemVersion]''';
}
