import 'dart:async';

import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/hiddifycore/init_signal.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'panel_notifier.g.dart';

/// The small panel's users, as the app's core keeps them. A change goes to the running connection
/// with the settings (ConfigOptions.singboxConfigOptions).
@Riverpod(keepAlive: true)
class PanelUsersNotifier extends _$PanelUsersNotifier {
  @override
  Future<List<SingboxPanelUser>> build() async =>
      _users(await ref.read(hiddifyCoreServiceProvider).panelUsers());

  /// What the users' links are made of ([SingboxPanelOption.keys]); empty without users. As secret as their passwords.
  String get keys => _keys;
  String _keys = '';

  List<SingboxPanelUser> _users(PanelUserList list) {
    _keys = list.keys;
    return [
      for (final user in list.users) SingboxPanelUser(id: user.id, name: user.name, password: user.password),
    ];
  }

  /// Adds the user (with an empty id) or changes it, and returns it. A refused one throws with the core's reason.
  Future<SingboxPanelUser> save({String id = '', required String name, required String password}) async {
    final list = await ref
        .read(hiddifyCoreServiceProvider)
        .panelSaveUser(PanelUser(id: id, name: name, password: password));
    final users = _users(list);
    state = AsyncData(users);
    return users.firstWhere((user) => user.name == name);
  }

  Future<void> delete(String id) async {
    final core = ref.read(hiddifyCoreServiceProvider);
    // the connection's core may be another one (a VPN service), with its own count of this user
    await core.panelResetTraffic(id);
    state = AsyncData(_users(await core.panelDeleteUser(id)));
  }

  Future<void> resetTraffic(String id) async {
    await ref.read(hiddifyCoreServiceProvider).panelResetTraffic(id);
    ref.invalidate(panelStatusProvider);
  }
}

/// The users' traffic and what their devices need, asked again every few seconds while shown.
final panelStatusProvider = FutureProvider.autoDispose<PanelStatusResponse>((ref) async {
  ref.watch(coreRestartSignalProvider);
  ref.watch(serviceRunningProvider);
  final timer = Timer(const Duration(seconds: 5), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return ref.read(hiddifyCoreServiceProvider).panelStatus();
});
