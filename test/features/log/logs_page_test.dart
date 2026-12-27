import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/logger/logger_setup.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/log/overview/logs_page.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  void add(int from, int count) {
    for (var i = from; i < from + count; i++) {
      // rows of different heights, as the core's lines are
      logRing.add(LogRecord(Level.SEVERE, 'line-$i ${'word ' * (i % 40)}', 'core.singbox'));
    }
  }

  Finder line(int i) => find.textContaining('line-$i ');

  Future<void> open(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    logRing.clear();
    final container = ProviderContainer(
      overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())],
    );
    addTearDown(container.dispose);
    await tester.runAsync(() => container.read(sharedPreferencesProvider.future));
    await tester.runAsync(() => container.read(translationsProvider.future));
    add(0, logRing.capacity);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MaterialApp(home: LogsPage())),
    );
  }

  /// The page's timer looks for new lines every 400 ms.
  Future<void> poll(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  // #3109: a jump from the oldest line to the newest laid out every line between them in one frame
  testWidgets('opens on the newest line and builds only the rows near it', (tester) async {
    final built = <String>{};
    debugOnRebuildDirtyWidget = (element, _) {
      if (element.widget case Text(:final data?) when data.startsWith('line-')) built.add(data);
    };
    try {
      await open(tester);
      await poll(tester);
    } finally {
      debugOnRebuildDirtyWidget = null;
    }
    expect(line(logRing.capacity - 1).hitTestable(), findsOneWidget);
    expect(built.length, lessThan(60));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('follows new lines at the end, stands still above it, and goes on after a filter', (tester) async {
    await open(tester);
    final next = logRing.capacity;
    add(next, 1);
    await poll(tester);
    expect(line(next).hitTestable(), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, 600));
    await tester.pump();
    final reading = tester.widgetList<Text>(find.textContaining('line-').hitTestable()).first.data!;
    final at = tester.getTopLeft(find.text(reading));
    add(next + 1, 50);
    await poll(tester);
    expect(tester.getTopLeft(find.text(reading)), at);

    await tester.enterText(find.byType(TextField), 'line-${next + 50}');
    await poll(tester);
    expect(line(next + 50).hitTestable(), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    add(next + 51, 1);
    await poll(tester);
    expect(line(next + 51).hitTestable(), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, 300));
    await tester.pump();
    add(next + 52, 1);
    await poll(tester);
    expect(line(next + 52), findsNothing);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pump();
    await tester.pump();
    expect(line(next + 52).hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a few lines stand at the top', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
    add(0, 2);
    await poll(tester);
    expect(tester.getTopLeft(line(0)).dy, lessThan(120));
    expect(tester.getTopLeft(line(1)).dy, greaterThan(tester.getTopLeft(line(0)).dy));
    await tester.pumpWidget(const SizedBox());
  });
}
