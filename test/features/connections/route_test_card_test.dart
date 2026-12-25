import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/connections/notifier/connections_notifier.dart';
import 'package:hiddify/features/connections/widget/route_test_card.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _Result extends RouteTestNotifier {
  _Result(this.response);

  final RouteTestResponse response;

  @override
  AsyncValue<RouteTestResponse>? build() => AsyncData(response);

  @override
  String get target => 'example.com';
}

void main() {
  Future<void> show(WidgetTester tester, RouteTestResponse response) async {
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        routeTestNotifierProvider.overrideWith(() => _Result(response)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: RouteTestCard())),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // #3079: "Other traffic" set to Block is a last rule with no condition, so it has no text
  testWidgets('names the rule that blocks the other traffic', (tester) async {
    await show(tester, RouteTestResponse(ruleIndex: 9, action: 'reject', error: 'rejected'));
    expect(find.text('[9] Other traffic => reject'), findsOneWidget);
    expect(find.text('Blocked'), findsOneWidget);
    expect(find.text('Route of example.com'), findsOneWidget);
  });

  testWidgets('shows a rule by its own text', (tester) async {
    await show(tester, RouteTestResponse(ruleIndex: 4, rule: 'domain_suffix=a.example', action: 'reject', error: 'rejected'));
    expect(find.text('[4] domain_suffix=a.example => reject'), findsOneWidget);
  });
}
