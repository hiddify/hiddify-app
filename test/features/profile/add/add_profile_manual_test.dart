import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/add/add_profile_modal.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAddProfileNotifier extends AddProfileNotifier {
  final calls = <({String url, UserOverride userOverride})>[];

  @override
  AsyncValue<Unit?> build() => const AsyncData(null);

  @override
  Future<void> addManual({required String url, required UserOverride userOverride}) async {
    calls.add((url: url, userOverride: userOverride));
  }
}

void main() {
  Future<_FakeAddProfileNotifier> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final fake = _FakeAddProfileNotifier();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          addProfileNotifierProvider.overrideWith(() => fake),
        ],
        child: const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: AddProfileManual()))),
      ),
    );
    await tester.pumpAndSettle();
    return fake;
  }

  Future<void> submit(WidgetTester tester, {required String name, required String url}) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), name);
    await tester.enterText(fields.at(1), url);
    await tester.tap(find.widgetWithText(FilledButton, AppLocale.en.buildSync().common.add));
    await tester.pumpAndSettle();
  }

  testWidgets('a subscription link added without a name gets its name from the subscription', (tester) async {
    final fake = await pump(tester);
    await submit(tester, name: '', url: 'https://example.com/sub/my-servers');
    expect(fake.calls, hasLength(1));
    expect(fake.calls.single.url, 'https://example.com/sub/my-servers');
    // null lets ProfileParser.parse take the name from the headers or the link
    expect(fake.calls.single.userOverride.name, isNull);
  });

  testWidgets('a name the user typed is kept', (tester) async {
    final fake = await pump(tester);
    await submit(tester, name: '  Mine  ', url: 'https://example.com/sub');
    expect(fake.calls.single.userOverride.name, 'Mine');
  });

  testWidgets('a link that is not a URL is still refused', (tester) async {
    final fake = await pump(tester);
    await submit(tester, name: '', url: 'not a url');
    expect(fake.calls, isEmpty);
  });
}
