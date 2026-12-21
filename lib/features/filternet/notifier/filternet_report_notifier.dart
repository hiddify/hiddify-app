import 'dart:async';
import 'dart:io';

import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/features/filternet/data/filternet_report_server.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;

/// The FilterNet project, credited on the page and in the report.
final filternetRepoUri = Uri.parse('https://github.com/v7lthronyx1/filternet');

/// The report is one HTML page.
const filternetReportMimeType = 'text/html';

/// The region code sent to the core, which has a config for every region FilterNet lists, so a new
/// one works without a new app version; other (no region) uses the global servers.
String filternetRegion(Region region) => switch (region) {
  Region.other => 'global',
  _ => region.name,
};

/// The report opens in Persian for a Persian app, else in English; it has a switch for both.
String filternetLang(AppLocale locale) => locale.languageCode == 'fa' ? 'fa' : 'en';

/// What the next run asks for: the region of the routing settings and the app's language.
final filternetReportRequestProvider = Provider.autoDispose<FilternetReportRequest>(
  (ref) => FilternetReportRequest(
    lang: filternetLang(ref.watch(translationsProvider).requireValue.$meta.locale),
    region: filternetRegion(ref.watch(ConfigOptions.region)),
  ),
);

/// Runs FilterNet on the front core; replaced in tests.
final filternetReportSourceProvider = Provider<Stream<FilternetReportEvent> Function(FilternetReportRequest)>(
  (ref) => ref.watch(hiddifyCoreServiceProvider).filternetReport,
);

/// Where the reports are written: `filternet` in the app's temporary folder, until the user saves
/// or shares one. On Android this folder is shared by the app's FileProvider
/// (`res/xml/update_paths.xml`), so "Open the report" can hand the file to a browser.
final filternetReportDirProvider = Provider<Directory>(
  (ref) => Directory(
    '${ref.watch(appDirectoriesProvider).requireValue.tempDir.path}${Platform.pathSeparator}filternet',
  ),
);

final filternetUseLoopbackServerProvider = Provider<bool>((ref) => PlatformUtils.isIOS);

final filternetUseDirectFileLaunchProvider = Provider<bool>((ref) => PlatformUtils.isMacOS);

final filternetOpenFileProvider = Provider<Future<bool> Function(File, {required String mimeType})>(
  (ref) => UriUtils.tryOpenFile,
);

/// On iOS the report is served by the app itself, so it opens in an in-app browser
/// (`SFSafariViewController`): the app stays in the foreground and the server stays alive. An
/// external Safari would suspend the app, and with it the server, within seconds.
final filternetLaunchUriProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => (uri) => UriUtils.tryLaunch(
    uri,
    mode: PlatformUtils.isIOS ? LaunchMode.inAppBrowserView : LaunchMode.externalApplication,
  ),
);

final filternetShareReportProvider = Provider<Future<bool> Function(File)>(
  (ref) => (file) => UriUtils.tryShareFile(Uri.file(file.path), mimeType: filternetReportMimeType),
);

sealed class FilternetReportState {
  const FilternetReportState();
}

class FilternetIdle extends FilternetReportState {
  const FilternetIdle();
}

class FilternetRunning extends FilternetReportState {
  const FilternetRunning({this.percent = 0, this.stage = ''});
  final int percent;
  final String stage; // region, probes, speedtest, analyze
}

class FilternetDone extends FilternetReportState {
  const FilternetDone(this.file);
  final File file;
}

class FilternetFailed extends FilternetReportState {
  const FilternetFailed(this.error);
  final Object error;
}

/// The core ended the stream without sending the report.
class FilternetNoReport implements Exception {
  const FilternetNoReport();
}

/// One FilterNet run at a time, while the page shows it: leaving the page cancels the stream, and
/// the core stops the run.
final filternetReportNotifierProvider = NotifierProvider.autoDispose<FilternetReportNotifier, FilternetReportState>(
  FilternetReportNotifier.new,
);

class FilternetReportNotifier extends Notifier<FilternetReportState> with AppLogger {
  StreamSubscription<FilternetReportEvent>? _run;
  FilternetReportServer? _reportServer;
  File? _reportServerFile;

  @override
  FilternetReportState build() {
    ref.onDispose(() {
      _run?.cancel();
      _closeReportServer();
    });
    return const FilternetIdle();
  }

  void _closeReportServer() {
    final server = _reportServer;
    _reportServer = null;
    _reportServerFile = null;
    if (server != null) unawaited(server.close());
  }

  void start() {
    if (state is FilternetRunning) return;
    _closeReportServer();
    final request = ref.read(filternetReportRequestProvider);
    final source = ref.read(filternetReportSourceProvider);
    state = const FilternetRunning();
    late final StreamSubscription<FilternetReportEvent> run;
    var reported = false;
    run = source(request).listen(
      (event) {
        if (!event.done) {
          state = FilternetRunning(percent: event.percent, stage: event.stage);
          return;
        }
        reported = true;
        try {
          final file = _write(event.html);
          if (ref.mounted && _run == run) {
            _closeReportServer();
            state = FilternetDone(file);
          }
        } catch (e, st) {
          loggy.warning('writing the filternet report failed', e, st);
          if (ref.mounted && _run == run) state = FilternetFailed(e);
        }
      },
      onError: (Object e, StackTrace st) {
        loggy.warning('filternet report failed', e, st);
        if (ref.mounted && _run == run) state = FilternetFailed(e);
      },
      onDone: () {
        if (!reported && ref.mounted && _run == run) state = const FilternetFailed(FilternetNoReport());
      },
      cancelOnError: true,
    );
    _run = run;
  }

  Future<bool> openReport(File file) async {
    final useLoopback = ref.read(filternetUseLoopbackServerProvider);
    final useDirectFileLaunch = ref.read(filternetUseDirectFileLaunchProvider);
    final openFile = ref.read(filternetOpenFileProvider);
    final launch = ref.read(filternetLaunchUriProvider);
    final share = ref.read(filternetShareReportProvider);
    if (useLoopback) {
      if (_reportServer == null || _reportServerFile?.path != file.path) {
        _closeReportServer();
        FilternetReportServer? started;
        try {
          started = await FilternetReportServer.start(file);
        } catch (e, st) {
          loggy.warning('starting filternet report server failed', e, st);
          return share(file);
        }
        if (!ref.mounted) {
          unawaited(started.close());
          return false;
        }
        _closeReportServer();
        _reportServer = started;
        _reportServerFile = file;
      }
      final opened = await launch(_reportServer!.url);
      if (!opened) return share(file);
      return true;
    }
    if (useDirectFileLaunch) {
      final opened = await launch(Uri.file(file.path));
      if (!opened) return share(file);
      return true;
    }
    return openFile(file, mimeType: filternetReportMimeType);
  }

  /// Stops a run; what it found so far is dropped, since a report of a cut run would be wrong.
  void stop() {
    unawaited(_run?.cancel());
    _run = null;
    _closeReportServer();
    state = const FilternetIdle();
  }

  /// Written at once: the report is a few dozen kilobytes.
  File _write(List<int> html) {
    final dir = ref.read(filternetReportDirProvider);
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final name =
        'filternet-report-${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}.html';
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(html, flush: true);
    return file;
  }
}
