import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/hotkeys/data/hotkey_preferences.dart';
import 'package:hiddify/features/hotkeys/data/hotkeys_channel.dart';
import 'package:hiddify/features/hotkeys/model/hotkey.dart';
import 'package:hiddify/features/hotkeys/notifier/global_hotkeys_notifier.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The native side: records what is registered, and refuses the ids in [refuse].
class _FakeChannel implements HotkeysChannel {
  final calls = <Map<int, Hotkey>>[];
  Set<int> refuse = {};
  void Function(int id)? onPressed;

  @override
  Future<Set<int>> setHotkeys(Map<int, Hotkey> hotkeys) async {
    calls.add(Map.of(hotkeys));
    return hotkeys.keys.where(refuse.contains).toSet();
  }

  @override
  void setPressedHandler(void Function(int id)? onPressed) => this.onPressed = onPressed;
}

class _FakeActions implements HotkeyActions {
  final ran = <HotkeyAction>[];

  @override
  Future<String?> run(HotkeyAction action) async {
    ran.add(action);
    return null;
  }
}

// #2856: global hotkeys to toggle the connection and to switch the service mode.
void main() {
  late _FakeChannel channel;
  late _FakeActions actions;

  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    channel = _FakeChannel();
    actions = _FakeActions();
    final container = ProviderContainer(
      overrides: [
        hotkeysChannelProvider.overrideWithValue(channel),
        hotkeyActionsProvider.overrideWithValue(actions),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    container.listen(globalHotkeysNotifierProvider, (_, _) {});
    await pumpEventQueue();
    return container;
  }

  final ctrlAltH = Hotkey('H', {HotkeyModifier.ctrl, HotkeyModifier.alt});
  final ctrlF5 = Hotkey('F5', {HotkeyModifier.ctrl});

  group('GlobalHotkeysNotifier', skip: !PlatformUtils.isDesktop, () {
    test('both are off by default: nothing is registered', () async {
      final c = await containerWith({});
      expect(c.read(HotkeyPreferences.toggleConnection), isNull);
      expect(c.read(HotkeyPreferences.cycleServiceMode), isNull);
      expect(channel.calls, [<int, Hotkey>{}]);
      expect(c.read(globalHotkeysNotifierProvider), isEmpty);
    });

    test('registers the saved hotkeys at start, and an invalid saved value as off', () async {
      await containerWith({'hotkey_toggle_connection': 'ctrl+alt+H', 'hotkey_cycle_service_mode': 'H'});
      expect(channel.calls.last, {HotkeyAction.toggleConnection.id: ctrlAltH});
    });

    test('registers again when a hotkey changes, and unregisters a cleared one', () async {
      final c = await containerWith({});
      await c.read(HotkeyPreferences.cycleServiceMode.notifier).update(ctrlF5);
      await pumpEventQueue();
      expect(channel.calls.last, {HotkeyAction.cycleServiceMode.id: ctrlF5});
      expect((await SharedPreferences.getInstance()).getString('hotkey_cycle_service_mode'), 'ctrl+F5');

      await c.read(HotkeyPreferences.cycleServiceMode.notifier).update(null);
      await pumpEventQueue();
      expect(channel.calls.last, <int, Hotkey>{});
      expect((await SharedPreferences.getInstance()).getString('hotkey_cycle_service_mode'), '');
    });

    test('keeps the actions whose hotkey the system refused', () async {
      final c = await containerWith({});
      channel.refuse = {HotkeyAction.toggleConnection.id};
      await c.read(HotkeyPreferences.toggleConnection.notifier).update(ctrlAltH);
      await c.read(HotkeyPreferences.cycleServiceMode.notifier).update(ctrlF5);
      await pumpEventQueue();
      expect(c.read(globalHotkeysNotifierProvider), {HotkeyAction.toggleConnection});

      channel.refuse = {};
      await c.read(HotkeyPreferences.toggleConnection.notifier).update(Hotkey('J', {HotkeyModifier.meta}));
      await pumpEventQueue();
      expect(c.read(globalHotkeysNotifierProvider), isEmpty);
    });

    test('the same keys for both actions: the first keeps them, the other is refused', () async {
      final c = await containerWith({
        'hotkey_toggle_connection': 'ctrl+F5',
        'hotkey_cycle_service_mode': 'ctrl+F5',
      });
      expect(channel.calls.last, {HotkeyAction.toggleConnection.id: ctrlF5});
      expect(c.read(globalHotkeysNotifierProvider), {HotkeyAction.cycleServiceMode});
    });

    test('a pressed hotkey runs its action, in order; an unknown id does nothing', () async {
      await containerWith({'hotkey_toggle_connection': 'ctrl+alt+H', 'hotkey_cycle_service_mode': 'ctrl+F5'});
      channel.onPressed!(HotkeyAction.cycleServiceMode.id);
      channel.onPressed!(HotkeyAction.toggleConnection.id);
      channel.onPressed!(99);
      await pumpEventQueue();
      expect(actions.ran, [HotkeyAction.cycleServiceMode, HotkeyAction.toggleConnection]);
    });

    test('while recording nothing is registered and a press does nothing; then all again', () async {
      final c = await containerWith({'hotkey_toggle_connection': 'ctrl+alt+H'});
      channel.refuse = {HotkeyAction.toggleConnection.id};
      final notifier = c.read(globalHotkeysNotifierProvider.notifier);
      await notifier.pauseForRecording();
      expect(channel.calls.last, <int, Hotkey>{});
      channel.onPressed!(HotkeyAction.toggleConnection.id);
      await pumpEventQueue();
      expect(actions.ran, isEmpty);

      await notifier.resumeAfterRecording();
      expect(channel.calls.last, {HotkeyAction.toggleConnection.id: ctrlAltH});
      expect(c.read(globalHotkeysNotifierProvider), {HotkeyAction.toggleConnection});
    });
  });
}
