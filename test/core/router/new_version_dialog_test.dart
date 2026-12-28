import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/router/dialog/widgets/new_version_dialog.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';
import 'package:hiddify/features/app_update/notifier/app_updater.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Never finds a downloaded release, so the dialog stays in its first state.
class _IdleUpdater extends AppUpdater {
  @override
  Future<void> findDownloaded(RemoteVersionEntity release) async {}
}

void main() {
  // the app's own font: the test's default one draws every letter a full square wide
  setUpAll(() async {
    final loader = FontLoader(FontFamily.hiddify);
    for (final style in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Hiddify-$style.ttf'));
    }
    await loader.load();
  });

  final release = RemoteVersionEntity(
    version: '6.2.0',
    buildNumber: '60200',
    releaseTag: 'v6.2.0',
    preRelease: false,
    url: 'https://example.com/release',
    publishedAt: DateTime(2026, 12),
    flavor: Environment.prod,
  );

  // hiddify-app#2974: in Persian on a phone, "ignore", "later" and "update now" did not fit one row,
  // and the dialog stacked the three buttons
  for (final (locale, width) in [
    (AppLocale.en, 412.0),
    (AppLocale.fa, 412.0),
    (AppLocale.ru, 412.0),
    (AppLocale.en, 360.0),
    (AppLocale.fa, 360.0),
  ]) {
    testWidgets('a ${width.round()}dp phone in ${locale.languageCode}: the actions stay in one row, and ignore is offered', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [
          translationsProvider.overrideWith((ref) => locale.build()),
          appUpdaterProvider.overrideWith(_IdleUpdater.new),
        ],
      );
      addTearDown(container.dispose);
      final t = (await tester.runAsync(() => container.read(translationsProvider.future)))!;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: ThemeData(fontFamily: FontFamily.hiddify),
            home: Builder(
              builder: (context) => Directionality(
                textDirection: locale == AppLocale.fa ? TextDirection.rtl : TextDirection.ltr,
                child: Scaffold(body: NewVersionDialog('6.1.0', release)),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final later = find.widgetWithText(TextButton, t.common.later);
      final update = find.widgetWithText(FilledButton, t.dialogs.newVersion.updateNow);
      expect(later, findsOneWidget);
      expect(update, findsOneWidget);
      expect(find.widgetWithText(TextButton, t.common.ignore), findsOneWidget);
      expect(tester.getTopLeft(later).dy, tester.getTopLeft(update).dy, reason: 'one row, not stacked');
      expect(find.byKey(const Key('new_version_share')), findsOneWidget);
    });
  }

  testWidgets('cannot be ignored: no ignore button', (tester) async {
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        appUpdaterProvider.overrideWith(_IdleUpdater.new),
      ],
    );
    addTearDown(container.dispose);
    final t = await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: Scaffold(body: NewVersionDialog('6.1.0', release, canIgnore: false))),
      ),
    );
    await tester.pump();
    expect(find.text(t.common.ignore), findsNothing);
  });
}
