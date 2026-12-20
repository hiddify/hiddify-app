import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// #2805: the widget's buttons and the quick settings rows turn settings on and off.
void main() {
  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final container = ProviderContainer(
      overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    return container;
  }

  test('the keys are the ones the Android widget sends (WidgetAction.key)', () {
    expect(QuickToggle.values.map((e) => e.key).toSet(), {
      'extra',
      'unblocker',
      'ipv6',
      'apps',
      'lan',
      'killswitch',
      'mode',
    });
    for (final toggle in QuickToggle.values) {
      expect(QuickToggle.fromKey(toggle.key), toggle);
    }
    expect(QuickToggle.fromKey('connect'), isNull);
  });

  test('extra security and the unblocker share the one chain status', () async {
    final c = await containerWith({});
    expect(quickToggleOn(c.read, QuickToggle.extraSecurity), isFalse);

    await flipQuickToggle(c.read, QuickToggle.extraSecurity);
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.extraSecurity);

    // the unblocker on turns extra security off
    await flipQuickToggle(c.read, QuickToggle.unblocker);
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.unblocker);
    expect(quickToggleOn(c.read, QuickToggle.extraSecurity), isFalse);

    await flipQuickToggle(c.read, QuickToggle.unblocker);
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.off);
  });

  test('a toggle link turns the setting to the state it asks for, once', () async {
    final c = await containerWith({});
    final on = Uri.parse('hiddify://widget/toggle/extra/on');
    await applyToggleLink(c.read, on);
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.extraSecurity);
    // the same tap again, from a widget not yet redrawn, leaves it on
    await applyToggleLink(c.read, on);
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.extraSecurity);
    // a link without the state is not followed
    await applyToggleLink(c.read, Uri.parse('hiddify://widget/toggle/extra'));
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.extraSecurity);
    await applyToggleLink(c.read, Uri.parse('hiddify://widget/toggle/extra/off'));
    expect(c.read(ConfigOptions.chainStatus), ChainStatus.off);
  });

  test('IPv6 on prefers IPv4 and keeps IPv6; off is IPv4 only', () async {
    final c = await containerWith({});
    expect(c.read(ConfigOptions.ipv6Mode), IPv6Mode.ipv4Only);
    await flipQuickToggle(c.read, QuickToggle.ipv6);
    expect(c.read(ConfigOptions.ipv6Mode), IPv6Mode.preferIPv4);
    await flipQuickToggle(c.read, QuickToggle.ipv6);
    expect(c.read(ConfigOptions.ipv6Mode), IPv6Mode.ipv4Only);
  });

  test('connection sharing turns on and off', () async {
    final c = await containerWith({});
    await flipQuickToggle(c.read, QuickToggle.lanSharing);
    expect(c.read(ConfigOptions.allowConnectionFromLan), isTrue);
    await flipQuickToggle(c.read, QuickToggle.lanSharing);
    expect(c.read(ConfigOptions.allowConnectionFromLan), isFalse);
  });

  test('proxy mode turns VPN mode back on', () async {
    final c = await containerWith({'service-mode': 'proxy'});
    expect(quickToggleOn(c.read, QuickToggle.mode), isTrue);
    await flipQuickToggle(c.read, QuickToggle.mode);
    expect(c.read(ConfigOptions.serviceMode), ServiceMode.tun);
  });
}
