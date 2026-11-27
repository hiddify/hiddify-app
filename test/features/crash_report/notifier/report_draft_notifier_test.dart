import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/crash_report/notifier/report_draft_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<ProviderContainer> start() async {
    final container = ProviderContainer();
    await container.read(sharedPreferencesProvider.future);
    return container;
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('what was written is there when the report is opened again, after the app was closed too', () async {
    final first = await start();
    await first.read(reportDraftProvider.notifier).update('it disconnects every minute');
    first.dispose();

    final second = await start();
    addTearDown(second.dispose);
    expect(second.read(reportDraftProvider), 'it disconnects every minute');
  });

  test('a sent report leaves no draft behind', () async {
    final container = await start();
    addTearDown(container.dispose);
    final draft = container.read(reportDraftProvider.notifier);
    await draft.update('it disconnects');
    await draft.clear();
    expect(container.read(reportDraftProvider), isEmpty);
    final prefs = container.read(sharedPreferencesProvider).requireValue;
    expect(prefs.containsKey(ReportDraftNotifier.key), isFalse);
  });
}
