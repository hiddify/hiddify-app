import 'package:fpdart/fpdart.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/core/utils/exception_handler.dart';
import 'package:hiddify/features/proxy/model/proxy_failure.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/grpc_errors.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/utils/custom_loggers.dart';

abstract interface class ProxyRepository {
  /// Every group of the core: the main one first, then the others, such as the groups of the
  /// routing rules' proxy filters.
  Stream<Either<ProxyFailure, OutboundGroupList>> watchProxies();
  Stream<Either<ProxyFailure, OutboundGroupList>> watchActiveProxies();
  TaskEither<ProxyFailure, Unit> selectProxy(String groupTag, String outboundTag);
  TaskEither<ProxyFailure, Unit> urlTest(String groupTag);

  /// Tests the proxies [tags], a few at a time, also the ones keep top left at rest.
  TaskEither<ProxyFailure, Unit> urlTestProxies(List<String> tags);

  /// Tests the upload speed of [tag], or of each proxy of a group; [parallel] is how many proxies
  /// the core measures at once. More than one share the link, and each shows less than it can.
  TaskEither<ProxyFailure, Unit> uploadTest(String tag, int bytes, {int parallel = 1});
  TaskEither<ProxyFailure, Unit> downloadTest(String tag, int bytes, {int parallel = 1});
  TaskEither<ProxyFailure, Unit> clearSpeedTests();

  /// Forgets which proxies the user picked before (OutboundInfo.lastUse).
  TaskEither<ProxyFailure, Unit> clearUsedMarks();

  /// Asks the search of [tag] (WARP endpoint, Psiphon route), which found nothing in its time, to
  /// search on with no time limit.
  TaskEither<ProxyFailure, Unit> startDeepSearch(String tag);

  /// Answers the form [id] the VPN server of [tag] waits with (OutboundInfo.authChallenge); [values] are by
  /// their field's key; [browser] instead for a sign-in on a web page.
  TaskEither<ProxyFailure, Unit> answerAuthChallenge(
    String tag,
    String id,
    Map<String, String> values, {
    AuthBrowserResult? browser,
  });

  /// The port of the proxy the sign-in page of [tag] goes through, open while the stream is listened to.
  Stream<int> signInProxy(String tag, String id);

  /// Checks which services work through [tag], on request only; the report comes again as each
  /// service answers.
  Stream<ServiceCheckReport> checkServices(String tag);

  /// The tag the running proxy [tag] has in [config], the content of its profile as saved.
  TaskEither<ProxyFailure, String> tagInProfile(String tag, String config);
}

class ProxyRepositoryImpl with ExceptionHandler, InfraLogger implements ProxyRepository {
  ProxyRepositoryImpl({required this.singbox, required this.rememberPick});

  final HiddifyCoreService singbox;

  /// Keeps the pick of a group for the cores of the other service modes (Preferences.selectedProxies).
  final Future<void> Function(String groupTag, String outboundTag) rememberPick;

  /// A core that went away under the stream is no error: iOS closes the connection of a suspended
  /// app, and every reconnect closes it too. Who listens opens the stream again.
  void _logWatchError(String what, Object error, StackTrace stackTrace) {
    if (isCoreGoneError(error)) {
      loggy.debug("stream of $what closed, the core is not reachable: ${(error as GrpcError).message}");
    } else {
      loggy.error("error watching $what", error, stackTrace);
    }
  }

  @override
  Stream<Either<ProxyFailure, OutboundGroupList>> watchProxies() {
    return singbox.watchGroups().handleExceptions((error, stackTrace) {
      _logWatchError("proxies", error, stackTrace);
      return ProxyUnexpectedFailure(error, stackTrace);
    });
  }

  @override
  Stream<Either<ProxyFailure, OutboundGroupList>> watchActiveProxies() {
    return singbox.watchActiveGroups().handleExceptions((error, stackTrace) {
      _logWatchError("active proxies", error, stackTrace);
      return ProxyUnexpectedFailure(error, stackTrace);
    });
  }

  @override
  TaskEither<ProxyFailure, Unit> selectProxy(String groupTag, String outboundTag) {
    return exceptionHandler(() async {
      try {
        final result = await singbox.selectOutbound(groupTag, outboundTag).mapLeft(ProxyUnexpectedFailure.new).run();
        if (result.isRight()) await rememberPick(groupTag, outboundTag);
        return result;
      } on GrpcError catch (e) {
        // The core selects before the slow part of its answer, so a late answer is no refusal: shown as
        // one, the page went back to a proxy that is not in use, and so did the next connection.
        if (e.code != StatusCode.deadlineExceeded) rethrow;
        await rememberPick(groupTag, outboundTag);
        return right(unit);
      }
    }, ProxyUnexpectedFailure.new);
  }

  @override
  TaskEither<ProxyFailure, Unit> urlTest(String groupTag) {
    return exceptionHandler(
      () => singbox.urlTest(groupTag).mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }

  @override
  TaskEither<ProxyFailure, Unit> urlTestProxies(List<String> tags) {
    return exceptionHandler(
      () => singbox.urlTest('', tags: tags).mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }

  @override
  TaskEither<ProxyFailure, Unit> uploadTest(String tag, int bytes, {int parallel = 1}) {
    return exceptionHandler(
      () => singbox.speedTest(tag, bytes, download: false, parallel: parallel).mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }

  @override
  TaskEither<ProxyFailure, Unit> downloadTest(String tag, int bytes, {int parallel = 1}) {
    return exceptionHandler(
      () => singbox.speedTest(tag, bytes, download: true, parallel: parallel).mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }

  @override
  TaskEither<ProxyFailure, Unit> clearSpeedTests() {
    return exceptionHandler(
      () => singbox.clearSpeedTests().mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }

  @override
  TaskEither<ProxyFailure, Unit> clearUsedMarks() {
    return exceptionHandler(
      () => singbox.clearUsedMarks().mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }

  @override
  TaskEither<ProxyFailure, Unit> startDeepSearch(String tag) {
    return exceptionHandler(
      () => singbox.startDeepSearch(tag).mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }

  @override
  TaskEither<ProxyFailure, Unit> answerAuthChallenge(
    String tag,
    String id,
    Map<String, String> values, {
    AuthBrowserResult? browser,
  }) {
    return exceptionHandler(
      () => singbox.answerAuthChallenge(tag, id, values, browser: browser).mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }

  @override
  Stream<int> signInProxy(String tag, String id) => singbox.signInProxy(tag, id);

  @override
  Stream<ServiceCheckReport> checkServices(String tag) => singbox.checkServices(tag);

  @override
  TaskEither<ProxyFailure, String> tagInProfile(String tag, String config) {
    return exceptionHandler(
      () => singbox.tagInProfile(tag, config).mapLeft(ProxyUnexpectedFailure.new).run(),
      ProxyUnexpectedFailure.new,
    );
  }
}
