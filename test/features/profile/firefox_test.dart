import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/firefox/native.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _PrivateDirectory extends PathProviderPlatform {
  _PrivateDirectory(this.dir);
  final Directory dir;

  @override
  Future<String> getApplicationSupportPath() async => dir.path;
}

void main() {
  test('the native Firefox library loads, validates settings and refuses to connect without an account', () async {
    final old = PathProviderPlatform.instance;
    final dir = await Directory.systemTemp.createTemp('firefox-test');
    PathProviderPlatform.instance = _PrivateDirectory(dir);
    addTearDown(() async {
      PathProviderPlatform.instance = old;
      await dir.delete(recursive: true);
    });
    final view = await firefoxCall('view');
    expect(view['accounts'], isEmpty);
    final settings = view['settings'] as Map<String, dynamic>;
    expect(settings['Transport'], 'h2');
    expect(
      (await firefoxCall('save', {
        'Settings': {...settings, 'Transport': 'invalid'},
      }))['error'],
      isNotNull,
    );
    final saved = await firefoxCall('save', {
      'Settings': {...settings, 'Transport': 'h3'},
    });
    expect((saved['settings'] as Map)['Transport'], 'h3');
    expect((await firefoxCall('start'))['error'], isNotNull);
    expect((await firefoxCall('subscribe'))['error'], isNotNull);
    expect(await firefoxCall('stop'), isEmpty);
  }, skip: !Platform.isMacOS && !Platform.isAndroid);
}
