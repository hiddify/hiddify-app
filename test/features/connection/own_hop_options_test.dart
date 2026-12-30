import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/connection/data/connection_repository.dart';
import 'package:hiddify/features/profile/data/profile_path_resolver.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/settings/data/config_option_data_providers.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Directories extends AppDirectories {
  _Directories(this.dir);
  final Directory dir;

  @override
  Future<Directories> build() async => (baseDir: dir, workingDir: dir, tempDir: dir);
}

ProfileEntity _profile(String id, UserOverride? override) =>
    ProfileEntity.local(id: id, active: true, name: id, lastUpdate: DateTime(2026), userOverride: override);

// #3133: what the core gets for profiles whose hops go through different profiles
void main() {
  test("each profile's options have the config of its own hop, over the settings' one", () async {
    SharedPreferences.setMockInitialValues({});
    final dir = Directory.systemTemp.createTempSync('own_hop');
    addTearDown(() => dir.deleteSync(recursive: true));
    final paths = ProfilePathResolver(dir);
    paths.directory.createSync();
    for (final id in ['a', 'b', 'settings']) {
      paths.file(id).writeAsStringSync('config-$id');
    }
    final container = ProviderContainer(overrides: [appDirectoriesProvider.overrideWith(() => _Directories(dir))]);
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    await container.read(appDirectoriesProvider.future);
    await container.read(ConfigOptions.unblockerMode.notifier).update(ChainMode.profile);
    await container.read(ConfigOptions.unblockerProfileId.notifier).update('settings');

    Future<Map<String, dynamic>> sent(UserOverride override) async {
      final options = container
          .read(configOptionRepositoryProvider)
          .fullOptionsOverrided(_profile('p', override).profileOverride())
          .getOrElse((failure) => throw failure);
      final json = (await withChainProfileContentFrom(options, paths, (id) async => {'keep-names': [id]})).toJson();
      return jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
    }

    final one = await sent(const UserOverride(chain: ChainStatus.unblocker, chainProfileId: 'a'));
    expect(one['chain-status'], 'unblocker');
    expect((one['unblocker'] as Map)['mode'], 'profile');
    expect((one['unblocker'] as Map)['profile'], {
      'id': 'a',
      'content': 'config-a',
      'filter': {
        'keep-names': ['a'],
      },
    });

    final other = await sent(const UserOverride(chain: ChainStatus.extraSecurity, chainProfileId: 'b'));
    expect(other['chain-status'], 'extra_security');
    expect((other['extra-security'] as Map)['mode'], 'profile');
    expect((other['extra-security'] as Map)['profile'], {
      'id': 'b',
      'content': 'config-b',
      'filter': {
        'keep-names': ['b'],
      },
    });

    final unset = await sent(const UserOverride(chain: ChainStatus.unblocker));
    expect((unset['unblocker'] as Map)['profile'], {
      'id': 'settings',
      'content': 'config-settings',
      'filter': {
        'keep-names': ['settings'],
      },
    });
  });
}
