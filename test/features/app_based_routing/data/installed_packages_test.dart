import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/app_based_routing/data/installed_packages.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const platform = MethodChannel('com.hiddify.app/platform');
  const plugin = MethodChannel('installed_apps');
  var pluginCalls = 0;

  setUp(() {
    pluginCalls = 0;
    messenger.setMockMethodCallHandler(plugin, (call) async {
      pluginCalls++;
      return [
        {
          'name': 'Browser',
          'package_name': 'org.example.browser',
          'version_name': '1',
          'version_code': 1,
          'platform_type': 'native_or_others',
          'installed_timestamp': 0,
          'is_system_app': false,
          'is_launchable_app': true,
        },
      ];
    });
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(platform, null);
    messenger.setMockMethodCallHandler(plugin, null);
  });

  test("the package names come without the plugin, which opens every app's package for its label", () async {
    messenger.setMockMethodCallHandler(platform, (call) async {
      expect(call.method, 'installed_package_names');
      return ['org.example.mail', 'org.example.bank'];
    });
    expect(await installedPackageNames(), {'org.example.mail', 'org.example.bank'});
    expect(pluginCalls, 0);
  });

  test("an engine without the app's own channel still gets them", () async {
    expect(await installedPackageNames(), {'org.example.browser'});
    expect(pluginCalls, 1);
  });
}
