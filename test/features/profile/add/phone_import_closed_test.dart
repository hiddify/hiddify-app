import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _Core implements HiddifyCoreService {
  @override
  TaskEither<String, LANIPResponse> getLANIP() => TaskEither.right(LANIPResponse(ip: '192.168.1.2'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  // #3211: it went on serving its page until the app closed
  test('a sheet closed while its server starts leaves no server', () async {
    final bound = Completer<void>();
    final binding = Completer<void>();
    final container = ProviderContainer(
      overrides: [
        hiddifyCoreServiceProvider.overrideWithValue(_Core()),
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
      ],
    );
    addTearDown(container.dispose);
    container.listen(translationsProvider, (_, _) {});
    await container.read(translationsProvider.future);
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await IOOverrides.runZoned(
      () async {
        final sheet = container.listen(phoneImportProvider, (_, _) {});
        await binding.future;
        sheet.close();
        await pumpEventQueue();
        bound.complete();
        await pumpEventQueue();
      },
      serverSocketBind: (address, port, {backlog = 0, v6Only = false, shared = false}) async {
        binding.complete();
        await bound.future;
        return socket;
      },
    );
    await expectLater(
      Socket.connect(InternetAddress.loopbackIPv4, port).then((s) => s.destroy()),
      throwsA(isA<SocketException>()),
    );
  });
}
