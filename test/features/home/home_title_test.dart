import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/features/home/widget/home_page.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // The logo SVG is decoded after the first frame. The title must already stand where it ends
  // up, or it jumps right when the logo arrives (#2789).
  testWidgets('the title does not move when the logo has been decoded', (tester) async {
    // On a phone the SVG arrives a moment after the first frame; the test bundle would hand it
    // over at once, so this one holds it back until released.
    final bundle = _HeldBundle();
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
        appInfoProvider.overrideWith(_AppInfo.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appInfoProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: DefaultAssetBundle(
            bundle: bundle,
            child: const Scaffold(body: HomeTitle()),
          ),
        ),
      ),
    );
    final title = find.textContaining('Hiddify', findRichText: true);
    final first = tester.getTopLeft(title);

    expect(bundle.held, isTrue);
    bundle.release.complete();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(title), first);
    expect(first.dx, greaterThanOrEqualTo(24 + 8));
  });

  for (final (locale, direction) in [(AppLocale.en, TextDirection.ltr), (AppLocale.fa, TextDirection.rtl)]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('the name stands on the bottom of the logo (${locale.name}, text x$scale)', (tester) async {
        final t = (await tester.runAsync(() => locale.build()))!;
        final container = ProviderContainer(
          overrides: [
            translationsProvider.overrideWith((ref) => t),
            appInfoProvider.overrideWith(_AppInfo.new),
          ],
        );
        addTearDown(container.dispose);
        await container.read(appInfoProvider.future);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: Directionality(
                  textDirection: direction,
                  child: Scaffold(appBar: AppBar(title: const HomeTitle())),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final logo = tester.getRect(find.byType(SvgPicture));
        final title = find.textContaining(t.common.appTitle, findRichText: true);
        final paragraph = tester.renderObject<RenderParagraph>(title);
        final baseline =
            tester.getTopLeft(title).dy +
            paragraph.getDryBaseline(paragraph.constraints, TextBaseline.alphabetic)!;

        expect(logo.size, const Size(24, 24));
        // the drawing ends 1.6 of its 64 units above the bottom of its box
        expect(logo.bottom - 24 * 1.6 / 64, moreOrLessEquals(baseline, epsilon: .5));
      });
    }
  }
}

class _AppInfo extends AppInfo {
  @override
  Future<AppInfoEntity> build() async => const AppInfoEntity(
    name: 'Hiddify',
    version: '5.9.15',
    buildNumber: '1',
    release: Release.general,
    operatingSystem: 'android',
    operatingSystemVersion: '12',
    environment: Environment.dev,
  );
}

class _HeldBundle extends CachingAssetBundle {
  final release = Completer<void>();
  bool held = false;

  @override
  Future<ByteData> load(String key) async {
    if (!release.isCompleted) held = true;
    await release.future;
    return rootBundle.load(key);
  }
}
