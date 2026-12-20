import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/utils/riverpod_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  // The bulk profile update reads its notifier with no listener, and the notifier is disposed once
  // its disposeDelay ends, whatever it is doing.
  const delay = Duration(minutes: 1);

  Provider<_Worker> workerProvider({required bool hold}) => Provider.autoDispose<_Worker>((ref) {
    ref.disposeDelay(delay);
    return _Worker(ref, hold: hold);
  });

  testWidgets('a provider read without a listener is disposed during a long action', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final worker = container.read(workerProvider(hold: false));
    Object? error;
    var done = false;
    worker.work(const Duration(minutes: 3)).then<void>((_) => done = true, onError: (Object e) => error = e);
    await tester.pump(const Duration(minutes: 4));
    expect(done, isFalse);
    expect(error, isNotNull, reason: 'the ref was used after the provider was disposed');
  });

  testWidgets('keepAliveWhile holds it for the whole action, then lets it go after the delay', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final worker = container.read(workerProvider(hold: true));
    Object? error;
    var done = false;
    worker.work(const Duration(minutes: 3)).then<void>((_) => done = true, onError: (Object e) => error = e);
    await tester.pump(const Duration(minutes: 3, seconds: 1));
    expect(error, isNull);
    expect(done, isTrue);
    expect(worker.disposed, isFalse, reason: 'it lingers for the delay after the action ends, for the caller that reads its state');
    await tester.pump(const Duration(minutes: 1, seconds: 1));
    expect(worker.disposed, isTrue);
  });
}

class _Worker {
  _Worker(this.ref, {required this.hold}) {
    ref.onDispose(() => disposed = true);
  }
  final Ref ref;
  final bool hold;
  static const delay = Duration(minutes: 1);
  bool disposed = false;

  Future<void> work(Duration takes) {
    Future<void> body() async {
      await Future<void>.delayed(takes);
      // what the update does after its download: it reads another provider through its ref
      ref.read(Provider((_) => 1));
    }

    return hold ? ref.keepAliveWhile(body, linger: delay) : body();
  }
}
