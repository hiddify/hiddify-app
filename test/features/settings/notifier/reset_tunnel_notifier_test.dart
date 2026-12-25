import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/features/settings/notifier/reset_tunnel/reset_tunnel_notifier.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _Service implements HiddifyCoreService {
  final done = Completer<Either<String, Unit>>();

  @override
  TaskEither<String, Unit> resetTunnel() => TaskEither(() => done.future);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Nothing on the settings page watches the notifier: it was disposed while iOS asked the user, and then failed
/// to write its result ("Cannot use the Ref ... after it has been disposed").
void main() {
  for (final (result, error) in [(right<String, Unit>(unit), null), (left<String, Unit>('denied'), 'denied')]) {
    test('a reset that takes long tells its end: ${error ?? 'done'}', () async {
      final service = _Service();
      final container = ProviderContainer(overrides: [hiddifyCoreServiceProvider.overrideWithValue(service)]);
      addTearDown(container.dispose);
      final run = container.read(resetTunnelNotifierProvider.notifier).run();
      await container.pump();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      service.done.complete(result);
      expect(await run, error);
    });
  }
}
