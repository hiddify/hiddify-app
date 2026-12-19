import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/overview/chain_timeline.dart';
import 'package:hiddify/features/chain/overview/chain_timeline_arrow.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A section of the chain page holds a tile with a long subtitle (the Psiphon "keep the same exit
/// IP" switch, issue 2950). The section must be as tall as the tile really is, so the next
/// section starts below it instead of being painted over.
void main() {
  late Translations t;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    t = await AppLocale.en.build();
  });

  Future<void> show(WidgetTester tester, {TextDirection direction = TextDirection.ltr}) async {
    tester.view.physicalSize = const Size(320, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [translationsProvider.overrideWith((ref) => t)]);
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    await tester.runAsync(() => container.read(sharedPreferencesProvider.future));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    ChainTimeline(
                      level: ChainTimelineLevel.mainProfile,
                      childeren: [
                        SwitchListTile(
                          key: const Key('tile'),
                          title: Text(t.pages.settings.chain.psiphon.keepServer),
                          subtitle: Text(t.pages.settings.chain.psiphon.keepServerMsg),
                          secondary: const Icon(Icons.push_pin_rounded),
                          value: false,
                          onChanged: (_) {},
                        ),
                      ],
                    ),
                    const SizedBox(key: Key('next'), height: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final direction in TextDirection.values) {
    testWidgets('a long subtitle stays inside its section ($direction)', (tester) async {
      await show(tester, direction: direction);
      expect(tester.takeException(), isNull);

      final tile = tester.getRect(find.byKey(const Key('tile')));
      final next = tester.getRect(find.byKey(const Key('next')));
      expect(tile.bottom, lessThanOrEqualTo(next.top));

      // the arrow runs along the whole section, beside the content
      final arrow = tester.getRect(find.byType(ChainTimelineArrow));
      expect(arrow.width, ChainTimelineArrow.width);
      expect(arrow.bottom, next.top);
      expect(arrow.top, lessThanOrEqualTo(tile.top));
      if (direction == TextDirection.ltr) {
        expect(arrow.left, ChainTimelineArrow.start);
        expect(arrow.right, lessThanOrEqualTo(tile.left));
      } else {
        expect(arrow.right, 320 - ChainTimelineArrow.start);
        expect(arrow.left, greaterThanOrEqualTo(tile.right));
      }
    });
  }
}
