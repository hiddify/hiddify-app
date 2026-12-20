import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/preferences/preferences_migration.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the proxies page filter of v6.1.0 is dropped, other filters stay', () async {
    SharedPreferences.setMockInitialValues({
      PreferencesMigration.versionKey: 5,
      'proxies_filter_max_ping': 200,
      'proxies_filter_protocol': 'vless',
      'proxies_filter_hide_invalid': true,
    });
    final preferences = await SharedPreferences.getInstance();

    await PreferencesMigration(sharedPreferences: preferences).migrate();

    expect(preferences.containsKey('proxies_filter_max_ping'), isFalse);
    expect(preferences.containsKey('proxies_filter_protocol'), isFalse);
    expect(preferences.getBool('proxies_filter_hide_invalid'), isTrue);
    expect(preferences.getInt(PreferencesMigration.versionKey), 6);
  });
}
