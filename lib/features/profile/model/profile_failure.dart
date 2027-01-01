import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/features/profile/model/download_problem.dart';
import 'package:hiddify/features/profile/model/received_subscription.dart';
import 'package:hiddify/features/settings/model/config_option_failure.dart';

part 'profile_failure.freezed.dart';

@freezed
sealed class ProfileFailure with _$ProfileFailure, Failure {
  const ProfileFailure._();

  @With<UnexpectedFailure>()
  const factory ProfileFailure.unexpected([Object? error, StackTrace? stackTrace]) = ProfileUnexpectedFailure;

  const factory ProfileFailure.notFound() = ProfileNotFoundFailure;

  @With<ExpectedFailure>()
  const factory ProfileFailure.invalidUrl([String? message]) = ProfileInvalidUrlFailure;

  /// The core could not read the profile; [message] says why. [received] is what was read, for the
  /// user to see in the details. [needPassword]: it is locked with a password that was not given, or was wrong.
  @With<ExpectedFailure>()
  const factory ProfileFailure.invalidConfig([
    String? message,
    ConfigOptionFailure? configOptionFailure,
    ReceivedSubscription? received,
    @Default(false) bool needPassword,
  ]) = ProfileInvalidConfigFailure;

  /// The subscription could not be downloaded; [detail] is in technical words, for support.
  @With<ExpectedFailure>()
  /// [certificateKey] is the key of a server whose certificate nobody signed.
  const factory ProfileFailure.download(DownloadProblem problem, {int? statusCode, String? detail, String? certificateKey}) =
      ProfileDownloadFailure;

  @With<ExpectedFailure>()
  const factory ProfileFailure.cancelByUser([String? message]) = ProfileCancelByUserFailure;

  /// A text holds [count] subscription links, more than the [max] one text may add.
  @With<ExpectedFailure>()
  const factory ProfileFailure.tooManyLinks({required int count, required int max}) = ProfileTooManyLinksFailure;

  /// Whether [error] is the server of the subscription [url] saying that there is no such subscription (any
  /// more). Another status says less: a server or a CDN that is down, busy or refuses this country answers too,
  /// and may be well again. Without TLS a page of the network, its filter or its sign-in, looks the same.
  static bool saysGone(String url, Object? error) =>
      error is ProfileDownloadFailure &&
      const [404, 410].contains(error.statusCode) &&
      Uri.tryParse(url.trim())?.scheme == 'https';

  /// Whether [error] is an answer of the server of the subscription [url], whatever it says: the device is online,
  /// and its network lets the server through. Without TLS the network itself may have answered.
  static bool isAnswer(String url, Object? error) =>
      error is ProfileDownloadFailure && error.statusCode != null && Uri.tryParse(url.trim())?.scheme == 'https';

  @override
  ({String type, String? message}) present(TranslationsEn t) {
    return switch (this) {
      ProfileUnexpectedFailure() => (type: t.errors.profiles.unexpected, message: null),
      ProfileNotFoundFailure() => (type: t.errors.profiles.notFound, message: null),
      ProfileInvalidUrlFailure(:final message) => (type: t.errors.profiles.invalidUrl, message: message),
      ProfileInvalidConfigFailure(:final message, :final configOptionFailure) =>
        configOptionFailure?.present(t) ?? (type: t.errors.profiles.invalidConfig, message: message),
      ProfileCancelByUserFailure(:final message) => (type: t.errors.profiles.canceledByUser, message: message),
      ProfileTooManyLinksFailure(:final count, :final max) => (
        type: t.pages.profiles.msg.add.tooManyLinks(count: count, max: max),
        message: null,
      ),
      ProfileDownloadFailure(:final problem, :final statusCode, :final detail) => _presentDownload(
        t,
        problem,
        statusCode,
        detail,
      ),
    };
  }

  /// The failure in plain words: the title, what happened, the things to try, then [detail].
  static PresentableError _presentDownload(TranslationsEn t, DownloadProblem problem, int? code, String? detail) {
    final text = problem.text(t, code: code);
    final tips = text.tips.map((tip) => '• $tip').join('\n');
    final errorCode = '${t.errors.download.errorCode}: ${problem.code(code)}';
    final details = detail == null || detail.isEmpty ? '' : '\n\n${t.errors.download.details}:\n$detail';
    return (type: text.title, message: '${text.why}\n\n$tips\n\n$errorCode$details');
  }
}
