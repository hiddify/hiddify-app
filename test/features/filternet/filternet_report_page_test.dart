import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/model/region.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/filternet/notifier/filternet_report_notifier.dart';
import 'package:hiddify/features/filternet/widget/filternet_report_page.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _FakeConnection extends ConnectionNotifier {
  _FakeConnection(this.statuses);
  final Stream<ConnectionStatus> statuses;

  @override
  Stream<ConnectionStatus> build() => statuses;
}

/// The app's folders, all in [dir].
class _Directories extends AppDirectories {
  _Directories(this.dir);

  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

class _RealHttpOverrides extends HttpOverrides {}

void main() {
  // "Open the report" on Android hands the file to a browser through the FileProvider, which
  // shares only the folders it lists: a report written elsewhere could not be opened (#2957)
  test("the report folder is one Android's FileProvider shares", () async {
    final temp = Directory.systemTemp.createTempSync('filternet_dir');
    addTearDown(() => temp.deleteSync(recursive: true));
    final container = ProviderContainer(overrides: [appDirectoriesProvider.overrideWith(() => _Directories(temp))]);
    addTearDown(container.dispose);
    await container.read(appDirectoriesProvider.future);
    final dir = container.read(filternetReportDirProvider);
    expect(dir.parent.path, temp.path);
    final name = dir.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    final paths = File('android/app/src/main/res/xml/update_paths.xml').readAsStringSync();
    expect(paths, contains('<cache-path name="filternet" path="$name/" />'));
  });

  test('the region and language of the request', () {
    expect(filternetRegion(Region.ir), 'ir');
    expect(filternetRegion(Region.cn), 'cn');
    expect(filternetRegion(Region.ru), 'ru');
    expect(filternetRegion(Region.tr), 'tr');
    expect(filternetRegion(Region.af), 'af');
    expect(filternetRegion(Region.other), 'global');
    expect(filternetLang(AppLocale.fa), 'fa');
    expect(filternetLang(AppLocale.en), 'en');
    expect(filternetLang(AppLocale.ru), 'en');
  });

  late StreamController<FilternetReportEvent> events;
  late StreamController<ConnectionStatus> connection;
  late List<FilternetReportRequest> runs;
  late bool cancelled;
  late Directory dir;

  Future<Translations> show(
    WidgetTester tester, {
    ConnectionStatus status = const ConnectionStatus.disconnected(),
    bool? useLoopback,
    bool? useDirectFileLaunch,
    Future<bool> Function(File, {required String mimeType})? onOpenFile,
    Future<bool> Function(Uri)? onLaunch,
    Future<bool> Function(File)? onShare,
  }) async {
    events = StreamController<FilternetReportEvent>(onCancel: () => cancelled = true);
    addTearDown(() => unawaited(events.close()));
    connection = StreamController<ConnectionStatus>.broadcast();
    addTearDown(() => unawaited(connection.close()));
    runs = [];
    cancelled = false;
    dir = Directory.systemTemp.createTempSync('filternet_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        connectionNotifierProvider.overrideWith(() => _FakeConnection(_statuses(status, connection.stream))),
        filternetReportRequestProvider.overrideWithValue(FilternetReportRequest(lang: 'en', region: 'ir')),
        filternetReportSourceProvider.overrideWithValue((request) {
          runs.add(request);
          return events.stream;
        }),
        filternetReportDirProvider.overrideWithValue(dir),
        if (useLoopback != null) filternetUseLoopbackServerProvider.overrideWithValue(useLoopback),
        if (useDirectFileLaunch != null) filternetUseDirectFileLaunchProvider.overrideWithValue(useDirectFileLaunch),
        if (onOpenFile != null) filternetOpenFileProvider.overrideWithValue(onOpenFile),
        if (onLaunch != null) filternetLaunchUriProvider.overrideWithValue(onLaunch),
        if (onShare != null) filternetShareReportProvider.overrideWithValue(onShare),
      ],
    );
    addTearDown(container.dispose);
    final t = await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(extensions: const [ConnectionButtonTheme.light]),
          home: const FilternetReportPage(),
        ),
      ),
    );
    await tester.pump();
    return t;
  }

  testWidgets('runs only when asked, shows the progress, then writes the report', (tester) async {
    final t = await show(tester);
    final fn = t.pages.filternet;
    expect(runs, isEmpty);
    expect(find.text(fn.credit), findsOneWidget);

    await tester.tap(find.text(fn.start));
    await tester.pump();
    expect(runs.single.region, 'ir');

    events.add(FilternetReportEvent(stage: 'speedtest', percent: 55));
    await tester.pump();
    expect(find.text(fn.running(percent: 55)), findsOneWidget);
    expect(find.text(fn.stages.speedtest), findsOneWidget);

    events.add(FilternetReportEvent(stage: 'done', percent: 100, done: true, html: utf8.encode('<html>ok</html>')));
    unawaited(events.close());
    await tester.pump();
    await tester.pump();
    final files = dir.listSync().whereType<File>().toList();
    expect(files, hasLength(1));
    expect(files.single.path, endsWith('.html'));
    expect(files.single.readAsStringSync(), '<html>ok</html>');
    expect(find.text(fn.done), findsOneWidget);
    expect(find.text(fn.open), findsOneWidget);
    // the end of the stream after the report is not a failure
    expect(find.text(fn.failed(error: fn.noReport)), findsNothing);
  });

  testWidgets('a stream that ends without the report is a failure', (tester) async {
    final t = await show(tester);
    final fn = t.pages.filternet;
    await tester.tap(find.text(fn.start));
    await tester.pump();
    unawaited(events.close());
    await tester.pump();
    expect(find.text(fn.failed(error: fn.noReport)), findsOneWidget);
    expect(find.text(fn.again), findsOneWidget);
  });

  testWidgets('does not run while connected', (tester) async {
    final t = await show(tester, status: const ConnectionStatus.connected());
    final fn = t.pages.filternet;
    expect(find.text(fn.disconnectFirst), findsOneWidget);
    await tester.tap(find.text(fn.start));
    await tester.pump();
    expect(runs, isEmpty);
  });

  testWidgets('connecting in the middle stops the run', (tester) async {
    final t = await show(tester);
    final fn = t.pages.filternet;
    await tester.tap(find.text(fn.start));
    await tester.pump();
    events.add(FilternetReportEvent(stage: 'probes', percent: 12));
    await tester.pump();
    expect(cancelled, isFalse);

    connection.add(const ConnectionStatus.connected());
    await tester.pump();
    await tester.pump();
    expect(cancelled, isTrue);
    expect(find.text(fn.start), findsOneWidget);
  });

  testWidgets('done state exposes distinct open, save and share buttons', (tester) async {
    final opened = <(File, String)>[];
    final shared = <File>[];
    final t = await show(
      tester,
      useLoopback: false,
      useDirectFileLaunch: false,
      onOpenFile: (file, {required mimeType}) async {
        opened.add((file, mimeType));
        return true;
      },
      onShare: (file) async {
        shared.add(file);
        return true;
      },
    );
    final fn = t.pages.filternet;

    await tester.tap(find.text(fn.start));
    await tester.pump();
    events.add(FilternetReportEvent(stage: 'done', percent: 100, done: true, html: utf8.encode('<html>ok</html>')));
    unawaited(events.close());
    await tester.pump();
    await tester.pump();

    expect(find.text(fn.open), findsOneWidget);
    expect(find.text(fn.save), findsOneWidget);
    expect(find.text(t.common.share), findsOneWidget);

    await tester.tap(find.text(fn.open));
    await tester.pump();
    expect(opened, hasLength(1));
    expect(opened.single.$1.path, endsWith('.html'));
    expect(opened.single.$2, filternetReportMimeType);
    expect(shared, isEmpty);

    await tester.tap(find.text(t.common.share));
    await tester.pump();
    expect(shared, hasLength(1));
    expect(shared.single.path, endsWith('.html'));
  });

  test('iOS open serves report via loopback HTTP and closes on dispose', () async {
    final tempDir = await Directory.systemTemp.createTemp('filternet_ios_open');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final file = File('${tempDir.path}/report.html')..writeAsStringSync('<html>ios</html>');
    final launched = <Uri>[];
    final shared = <File>[];
    final container = ProviderContainer(
      overrides: [
        filternetUseLoopbackServerProvider.overrideWithValue(true),
        filternetUseDirectFileLaunchProvider.overrideWithValue(false),
        filternetLaunchUriProvider.overrideWithValue((uri) async {
          launched.add(uri);
          return true;
        }),
        filternetShareReportProvider.overrideWithValue((sharedFile) async {
          shared.add(sharedFile);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    container.listen(filternetReportNotifierProvider, (_, _) {});

    final opened = await container.read(filternetReportNotifierProvider.notifier).openReport(file);
    expect(opened, isTrue);
    expect(launched, hasLength(1));
    expect(launched.single.scheme, 'http');
    expect(launched.single.host, '127.0.0.1');
    expect(shared, isEmpty);

    await HttpOverrides.runWithHttpOverrides(() async {
      final client = HttpClient();
      try {
        final response = await (await client.getUrl(launched.single)).close();
        expect(response.statusCode, HttpStatus.ok);
        expect(response.headers.contentType?.mimeType, 'text/html');
        expect(response.headers.value('content-disposition'), isNull);
        final body = await response.fold<List<int>>([], (all, chunk) => all..addAll(chunk));
        expect(utf8.decode(body), '<html>ios</html>');
      } finally {
        client.close(force: true);
      }
    }, _RealHttpOverrides());

    container.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    await HttpOverrides.runWithHttpOverrides(() async {
      final clientAfterDispose = HttpClient();
      try {
        await expectLater(
          clientAfterDispose.getUrl(launched.single).then((req) => req.close()),
          throwsA(isA<SocketException>()),
        );
      } finally {
        clientAfterDispose.close(force: true);
      }
    }, _RealHttpOverrides());
  });

  test('iOS open falls back to share when browser launch returns false', () async {
    final tempDir = await Directory.systemTemp.createTemp('filternet_ios_fallback');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final file = File('${tempDir.path}/report.html')..writeAsStringSync('<html>fallback</html>');
    final launched = <Uri>[];
    final shared = <File>[];
    final container = ProviderContainer(
      overrides: [
        filternetUseLoopbackServerProvider.overrideWithValue(true),
        filternetUseDirectFileLaunchProvider.overrideWithValue(false),
        filternetLaunchUriProvider.overrideWithValue((uri) async {
          launched.add(uri);
          return false;
        }),
        filternetShareReportProvider.overrideWithValue((sharedFile) async {
          shared.add(sharedFile);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    container.listen(filternetReportNotifierProvider, (_, _) {});

    final opened = await container.read(filternetReportNotifierProvider.notifier).openReport(file);
    expect(opened, isTrue);
    expect(launched, hasLength(1));
    expect(launched.single.host, '127.0.0.1');
    expect(shared, hasLength(1));
    expect(shared.single.path, file.path);
  });

  test('macOS open launches file URI and falls back to share when launch returns false', () async {
    final tempDir = await Directory.systemTemp.createTemp('filternet_macos_open');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final file = File('${tempDir.path}/report.html')..writeAsStringSync('<html>macos</html>');
    var allowLaunch = true;
    final launched = <Uri>[];
    final shared = <File>[];
    final container = ProviderContainer(
      overrides: [
        filternetUseLoopbackServerProvider.overrideWithValue(false),
        filternetUseDirectFileLaunchProvider.overrideWithValue(true),
        filternetLaunchUriProvider.overrideWithValue((uri) async {
          launched.add(uri);
          return allowLaunch;
        }),
        filternetShareReportProvider.overrideWithValue((sharedFile) async {
          shared.add(sharedFile);
          return true;
        }),
      ],
    );
    addTearDown(container.dispose);
    container.listen(filternetReportNotifierProvider, (_, _) {});

    final notifier = container.read(filternetReportNotifierProvider.notifier);
    expect(await notifier.openReport(file), isTrue);
    expect(launched, [Uri.file(file.path)]);
    expect(shared, isEmpty);

    allowLaunch = false;
    expect(await notifier.openReport(file), isTrue);
    expect(launched, [Uri.file(file.path), Uri.file(file.path)]);
    expect(shared.single.path, file.path);
  });
}

Stream<ConnectionStatus> _statuses(ConnectionStatus first, Stream<ConnectionStatus> rest) async* {
  yield first;
  yield* rest;
}
