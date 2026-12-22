import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/home/widget/forwarding_card.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class _Connection extends ConnectionNotifier {
  _Connection(this._status);

  final ConnectionStatus _status;

  @override
  Stream<ConnectionStatus> build() => Stream.value(_status);
}

class _Core implements HiddifyCoreService {
  _Core(this._result);

  final Either<String, Unit> _result;
  int calls = 0;

  @override
  TaskEither<String, Unit> disableEgressForwarding() => TaskEither(() async {
    calls++;
    return _result;
  });

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Toasts extends InAppNotificationController {
  final errors = <String>[];

  @override
  void showErrorToast(String message) => errors.add(message);
}

/// The card that says IP forwarding on the network adapter keeps the VPN from working (#3015).
void main() {
  late Translations t;
  late _Core core;
  late _Toasts toasts;

  setUp(() async {
    t = await AppLocale.en.build();
    toasts = _Toasts();
  });

  Future<void> show(WidgetTester tester, ConnectionStatus status, {Either<String, Unit>? result}) async {
    core = _Core(result ?? right(unit));
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => t),
        connectionNotifierProvider.overrideWith(() => _Connection(status)),
        hiddifyCoreServiceProvider.overrideWithValue(core),
        inAppNotificationControllerProvider.overrideWithValue(toasts),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: ForwardingCard())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('no server answering for another reason shows no card', (tester) async {
    await show(tester, const NoAvailableProxies());
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('it names the adapter, and turns forwarding off only when asked', (tester) async {
    await show(tester, const NoAvailableProxies(forwardingAdapter: 'Wi-Fi 2'));
    expect(find.textContaining('Wi-Fi 2'), findsOneWidget);
    expect(core.calls, 0);

    await tester.tap(find.text(t.connection.forwarding.turnOff));
    await tester.pumpAndSettle();
    expect(core.calls, 1);
    expect(toasts.errors, isEmpty);
  });

  testWidgets('a failure is told', (tester) async {
    await show(tester, const NoAvailableProxies(forwardingAdapter: 'Wi-Fi'), result: left('access denied'));
    await tester.tap(find.text(t.connection.forwarding.turnOff));
    await tester.pumpAndSettle();
    expect(toasts.errors, [t.connection.forwarding.failed]);
  });
}
