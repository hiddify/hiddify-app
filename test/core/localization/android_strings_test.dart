import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _res = 'android/app/src/main/res';

/// The texts of a `strings.xml` by their name.
Map<String, String> _strings(String folder) => {
  for (final match in RegExp(
    r'<string name="(\w+)">([^<]*)</string>',
  ).allMatches(File('$_res/$folder/strings.xml').readAsStringSync()))
    match.group(1)!: match.group(2)!,
};

/// The text at [path] of `assets/translations`, such as `connection.connect`.
String _appText(String locale, String path) {
  Object? node = jsonDecode(File('assets/translations/$locale.i18n.json').readAsStringSync());
  for (final key in path.split('.')) {
    node = (node! as Map<String, dynamic>)[key];
  }
  return node! as String;
}

/// The Android texts the app has too, by their path in `assets/translations`: the widget shows
/// Android's until the app sends its own (`home_widget_sync.dart`), so the two must not differ.
const _sameAsApp = {
  'shortcut_connect': 'connection.connect',
  'shortcut_disconnect': 'connection.disconnect',
  'widget_off': 'connection.tapToConnect',
  'widget_connecting': 'connection.connecting',
  'widget_disconnecting': 'connection.disconnecting',
  'widget_on': 'connection.connected',
  'widget_profile': 'common.profile',
  'widget_close': 'common.close',
  'widget_proxy': 'pages.proxies.activeProxy',
  'widget_connect': 'connection.connect',
  'widget_disconnect': 'connection.disconnect',
  'widget_timeout': 'common.timeout',
  'widget_insecure': 'pages.proxies.insecure.badge',
  'widget_open_app': 'pages.homeWidget.openApp',
  'widget_tap_again': 'pages.homeWidget.tapAgainToStop',
  'widget_add_profile': 'pages.profiles.add',
  'widget_ping': 'dialogs.proxyInfo.ping',
  'widget_a_update': 'pages.homeWidget.actions.update',
  'widget_a_profile': 'pages.homeWidget.actions.profile',
  'widget_a_extra': 'pages.homeWidget.actions.extra',
  'widget_a_unblocker': 'pages.homeWidget.actions.unblocker',
  'widget_a_ipv6': 'pages.homeWidget.actions.ipv6',
  'widget_a_apps': 'pages.homeWidget.actions.apps',
  'widget_a_lan': 'pages.homeWidget.actions.lan',
  'widget_a_killswitch': 'pages.homeWidget.actions.killswitch',
  'widget_a_mode': 'pages.homeWidget.actions.mode',
  'widget_c_title': 'pages.homeWidget.config.title',
  'widget_c_buttons': 'pages.homeWidget.config.buttons',
  'widget_c_buttons_hint': 'pages.homeWidget.config.buttonsHint',
  'widget_c_save': 'pages.homeWidget.config.save',
  'widget_c_no_profiles': 'pages.homeWidget.config.noProfiles',
};

void main() {
  final english = _strings('values');

  // The launcher (the app icon's menu, the widget list) and the notification read these without the
  // app: a text missing here is shown in English, and lint fails the release build.
  for (final folder in ['values-fa', 'values-ru', 'values-zh-rCN']) {
    test('$folder has every Android text', () {
      final texts = _strings(folder);
      expect(texts.keys.toSet(), english.keys.toSet());
      expect(texts.values.where((text) => text.trim().isEmpty), isEmpty);
    });
  }

  for (final (folder, locale) in [('values', 'en'), ('values-fa', 'fa'), ('values-ru', 'ru')]) {
    test('$folder says what the app says in $locale', () {
      final texts = _strings(folder);
      expect(
        {for (final key in _sameAsApp.keys) key: texts[key]},
        {for (final MapEntry(:key, :value) in _sameAsApp.entries) key: _appText(locale, value)},
      );
    });
  }
}
