import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/backup/overview/backup_page.dart';
import 'package:hiddify/gen/fonts.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader(FontFamily.hiddify);
    for (final style in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Hiddify-$style.ttf'));
    }
    await loader.load();
  });

  for (final (locale, width) in [(AppLocale.en, 412.0), (AppLocale.fa, 412.0), (AppLocale.en, 360.0)]) {
    testWidgets('backup page in ${locale.languageCode} at ${width.round()}dp shows its three actions', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => locale.build())]);
      addTearDown(container.dispose);
      final t = (await tester.runAsync(() => container.read(translationsProvider.future)))!;
      final b = t.pages.settings.backup;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: ThemeData(fontFamily: FontFamily.hiddify),
            home: Directionality(
              textDirection: locale == AppLocale.fa ? TextDirection.rtl : TextDirection.ltr,
              child: const BackupPage(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text(b.title), findsWidgets);
      expect(find.text(b.export.title), findsOneWidget);
      expect(find.text(b.restore.title), findsOneWidget);
      expect(find.text(b.reset.title), findsOneWidget);
      expect(find.text(b.secretWarning), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
