import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/hotkeys/model/hotkey.dart';

void main() {
  group('Hotkey.tryParse', () {
    test('reads the modifiers and the key, in any case and order', () {
      final hotkey = Hotkey.tryParse('Alt+ctrl+h')!;
      expect(hotkey.key, 'H');
      expect(hotkey.modifiers, {HotkeyModifier.ctrl, HotkeyModifier.alt});
      expect(Hotkey.tryParse(' shift + meta + F12 ')!.toJson(), 'shift+meta+F12');
      expect(Hotkey.tryParse('ctrl+space')!.key, 'Space');
      expect(Hotkey.tryParse('ctrl+7')!.key, '7');
    });

    test('an empty value is no hotkey (off)', () {
      expect(Hotkey.tryParse(''), isNull);
    });

    test('refuses a hotkey every desktop could not register', () {
      for (final value in [
        'H', // no modifier
        'ctrl', // no key
        'ctrl+', // empty key
        'ctrl++H',
        'ctrl+ctrl+H', // a repeated modifier
        'super+H', // an unknown modifier
        'ctrl+F13',
        'ctrl+Enter',
        'ctrl+HH',
        'ctrl+H+alt', // the key last
      ]) {
        expect(Hotkey.tryParse(value), isNull, reason: value);
      }
    });

    test('fromJson throws on a value that is not a hotkey', () {
      expect(() => Hotkey.fromJson('ctrl'), throwsFormatException);
      expect(Hotkey.fromJson('ctrl+A'), Hotkey('A', {HotkeyModifier.ctrl}));
    });
  });

  group('Hotkey format', () {
    test('writes the modifiers in a fixed order, then the key, and reads it back', () {
      final hotkey = Hotkey('H', {HotkeyModifier.meta, HotkeyModifier.shift, HotkeyModifier.ctrl, HotkeyModifier.alt});
      expect(hotkey.toJson(), 'ctrl+alt+shift+meta+H');
      expect(Hotkey.tryParse(hotkey.toJson()), hotkey);
      for (final key in Hotkey.keys) {
        final each = Hotkey(key, {HotkeyModifier.ctrl});
        expect(Hotkey.tryParse(each.toJson()), each, reason: key);
      }
    });

    test('the order of the modifiers does not make another hotkey', () {
      final a = Hotkey('A', {HotkeyModifier.shift, HotkeyModifier.ctrl});
      final b = Hotkey('A', {HotkeyModifier.ctrl, HotkeyModifier.shift});
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == Hotkey('A', {HotkeyModifier.ctrl}), isFalse);
    });

    test('the channel map has the id, the key and the modifier names', () {
      expect(Hotkey('F1', {HotkeyModifier.alt, HotkeyModifier.ctrl}).toChannel(2), {
        'id': 2,
        'key': 'F1',
        'modifiers': ['ctrl', 'alt'],
      });
    });

    test('shows the names of this platform', () {
      final hotkey = Hotkey('K', {HotkeyModifier.ctrl, HotkeyModifier.meta});
      expect(hotkey.present(TargetPlatform.windows), 'Ctrl+Win+K');
      expect(hotkey.present(TargetPlatform.linux), 'Ctrl+Super+K');
      expect(hotkey.present(TargetPlatform.macOS), 'Control+Command+K');
    });

    test('the constructor refuses what tryParse refuses', () {
      expect(() => Hotkey('A', {}), throwsArgumentError);
      expect(() => Hotkey('Enter', {HotkeyModifier.ctrl}), throwsArgumentError);
    });
  });

  test('keyOf maps the physical keys, whatever the layout, and nothing else', () {
    expect(Hotkey.keyOf(PhysicalKeyboardKey.keyQ), 'Q');
    expect(Hotkey.keyOf(PhysicalKeyboardKey.digit0), '0');
    expect(Hotkey.keyOf(PhysicalKeyboardKey.f12), 'F12');
    expect(Hotkey.keyOf(PhysicalKeyboardKey.space), 'Space');
    expect(Hotkey.keyOf(PhysicalKeyboardKey.enter), isNull);
    expect(Hotkey.keyOf(PhysicalKeyboardKey.controlLeft), isNull);
    expect(Hotkey.keys.length, 26 + 10 + 12 + 1);
  });
}
