import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:basic_utils/basic_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:grpc/grpc.dart';
import 'package:hiddify/hiddifycore/core_interface/service_credentials.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcommon/common.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/adminbgservice/admin_bg_service.pbgrpc.dart';

import 'test_grpc_server.dart';

/// Another program on the VPN service's port got the control secret with the app's first call.
void main() {
  test('the secret goes to the service with the pinned certificate only', () async {
    final service = _identity(), other = _identity();
    final credentials = serviceCredentials(service.certificate);

    final own = await _serve(service);
    expect((await _ask(own, credentials)).message, 'started');
    expect(own.secrets, ['the secret']);

    for (final impostor in [await _serve(other), await _serve(null)]) {
      await expectLater(_ask(impostor, credentials), throwsA(isA<GrpcError>()));
      expect(impostor.secrets, isEmpty);
    }
  });

  test('a service of a version without a certificate is spoken to as before', () async {
    final old = await _serve(null);
    expect((await _ask(old, serviceCredentials(null))).message, 'started');
  });

  test('the installed service keeps its certificate in its folder', () {
    final folder = Directory.systemTemp.createTempSync('service');
    addTearDown(() => folder.deleteSync(recursive: true));
    expect(readServiceCertificate(folder.path), isNull);
    File('${folder.path}/control.crt').writeAsStringSync('pem');
    expect(readServiceCertificate(folder.path), 'pem');
  });
}

typedef _Identity = ({String certificate, String key});

_Identity _identity() {
  final pair = CryptoUtils.generateRSAKeyPair();
  final key = pair.privateKey as RSAPrivateKey;
  final csr = X509Utils.generateRsaCsrPem(
    {'CN': '127.0.0.1'},
    key,
    pair.publicKey as RSAPublicKey,
    san: ['127.0.0.1', 'localhost'],
  );
  return (
    certificate: X509Utils.generateSelfSignedCertificate(
      key,
      csr,
      365,
      sans: ['127.0.0.1', 'localhost'],
      extKeyUsage: [ExtendedKeyUsage.SERVER_AUTH],
    ),
    key: CryptoUtils.encodeRSAPrivateKeyToPem(key),
  );
}

Future<_Service> _serve(_Identity? identity) async {
  final service = _Service();
  final server = Server.create(services: [service]);
  if (identity == null) {
    await serveTestCore(server);
  } else {
    await server.serve(
      address: '127.0.0.1',
      port: 0,
      security: ServerTlsCredentials(
        certificate: utf8.encode(identity.certificate),
        privateKey: utf8.encode(identity.key),
      ),
    );
  }
  service.port = server.port!;
  addTearDown(server.shutdown);
  return service;
}

Future<AdminBgResponse> _ask(_Service service, ChannelCredentials credentials) async {
  final channel = ClientChannel('127.0.0.1', port: service.port, options: ChannelOptions(credentials: credentials));
  try {
    return await HiddifyAdminBGClient(
      channel,
      options: CallOptions(metadata: {'x-hiddify-secret': 'the secret'}, timeout: const Duration(seconds: 5)),
    ).status(Empty());
  } finally {
    await channel.shutdown();
  }
}

class _Service extends HiddifyAdminBGServiceBase {
  int port = 0;
  final secrets = <String?>[];

  @override
  Future<AdminBgResponse> status(ServiceCall call, Empty request) async {
    secrets.add(call.clientMetadata?['x-hiddify-secret']);
    return AdminBgResponse(message: 'started');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}
