import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A connect waits its turn behind the check of a profile, which can take a minute. Stopped meanwhile, it started
/// all the same, while the app said it was disconnected.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a connect that is stopped while it waits for its turn does not start', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [rulesNotifierProvider.overrideWith(_NoRules.new)]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    final options = container.read(ConfigOptions.singboxConfigOptions).copyWith(enableTun: false);
    final core = _Core();
    final service = container.read(Provider((ref) => HiddifyCoreService(ref, core: core)));
    expect((await service.changeOptions(options).run()).isRight(), isTrue);

    core.busy = Completer<void>(); // something else has its turn
    final other = service.changeOptions(options).run();
    final start = service.start('a.json', 'A', false).run();
    await Future<void>.delayed(Duration.zero);
    await service.stop().run();
    core.busy!.complete();
    await other;
    expect((await start).isRight(), isTrue, reason: 'the user asked for it: no failure');
    expect(core.starts, 0);

    core.busy = null;
    await service.start('a.json', 'A', false).run();
    expect(core.starts, 1);
  });
}

class _NoRules extends RulesNotifier {
  @override
  List<Rule> build() => const [];
}

class _Core extends CoreInterface {
  Completer<void>? busy;
  int starts = 0;

  @override
  bool get managesLifecycle => true;

  @override
  Future<void> setOptions(SingboxConfigOption options) async => busy?.future;

  @override
  Future<void> startManaged(String path, String name, bool disableMemoryLimit) {
    starts++;
    return Future.error('no engine in a test');
  }

  @override
  Future<bool> stop({bool byUser = true}) async => true;
}
