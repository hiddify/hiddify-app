import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/data/ovpn_trust_store.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';

void main() {
  late Directory dir;
  late OvpnTrustStore store;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('ovpn-trust');
    final paths = ProfilePathResolver(dir);
    paths.directory.createSync(recursive: true);
    store = OvpnTrustStore(paths);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('keeps the digests by profile, beside its config and not as a .json', () async {
    expect(await store.read('a'), isEmpty);
    await store.add('a', {'vpn': 'x'});
    await store.add('a', {'vpn 2': 'y'});
    expect(await store.read('a'), {'vpn': 'x', 'vpn 2': 'y'});
    expect(await store.read('b'), isEmpty);
    final files = Directory('${dir.path}/configs').listSync().map((e) => e.path).toList();
    expect(files.where((f) => f.endsWith('.json')), isEmpty);

    await store.write('a', {'vpn': 'z'});
    expect(await store.read('a'), {'vpn': 'z'});
    await store.write('a', {});
    expect(Directory('${dir.path}/configs').listSync(), isEmpty);
    await store.add('a', {'vpn': 'x'});
    await store.delete('a');
    expect(await store.read('a'), isEmpty);
  });

  test('a file that can not be read keeps nothing', () async {
    File('${dir.path}/configs/a.ovpn-trust').writeAsStringSync('not json');
    expect(await store.read('a'), isEmpty);
  });
}
