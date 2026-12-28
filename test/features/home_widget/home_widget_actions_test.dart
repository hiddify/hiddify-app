import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/home_widget/home_widget_actions.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

// #2805: the widget's buttons and the quick settings rows turn settings on and off.
void main() {
  Future<ProviderContainer> containerWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        activeProfileProvider.overrideWithBuild((ref, _) => Stream.value(null)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    // the app always listens to it
    await container.listen(activeProfileProvider.future, (_, _) {}).read();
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

  test('a chain turned on from a widget asks for its provider terms only while they are missing', () async {
    final c = await containerWith({});
    await c.read(ConfigOptions.extraSecurityMode.notifier).update(ChainMode.warp);
    await c.read(ConfigOptions.unblockerMode.notifier).update(ChainMode.psiphon);
    final on = Uri.parse('hiddify://widget/toggle/extra/on');
    expect(chainTermsNeededFor(c.read, on), ChainMode.warp);
    expect(chainTermsNeededFor(c.read, Uri.parse('hiddify://widget/toggle/unblocker/on')), ChainMode.psiphon);
    // turning off, and the other buttons, need no terms
    expect(chainTermsNeededFor(c.read, Uri.parse('hiddify://widget/toggle/extra/off')), isNull);
    expect(chainTermsNeededFor(c.read, Uri.parse('hiddify://widget/toggle/ipv6/on')), isNull);

    await c.read(Preferences.warpConsentGiven.notifier).update(true);
    expect(chainTermsNeededFor(c.read, on), isNull);
    // a chain through a profile has no provider terms
    await c.read(ConfigOptions.unblockerMode.notifier).update(ChainMode.profile);
    expect(chainTermsNeededFor(c.read, Uri.parse('hiddify://widget/toggle/unblocker/on')), isNull);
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

  test('the widget opens the app for what asks the user or moves the VPN service', () async {
    final c = await containerWith({'flutter.warp-consent-given': true, 'flutter.psiphon-consent-given': true});
    final stopped = widgetTogglesNeedingApp(c.read);
    // the kill switch's warning is asked in the app
    expect(stopped, contains(QuickToggle.killSwitch));
    expect(stopped, isNot(contains(QuickToggle.extraSecurity)));
    // proxy only turns on in the app, for its manual setup dialog; off, or with the dialog hidden,
    // it needs no app
    expect(stopped, contains(QuickToggle.mode));
    final hidden = await containerWith({'flutter.hide-local-proxy-on-pick': true});
    expect(widgetTogglesNeedingApp(hidden.read), isNot(contains(QuickToggle.mode)));
    // the kill switch keeps VPN mode: the app says so
    final locked = await containerWith({'flutter.hide-local-proxy-on-pick': true, 'flutter.kill-switch': true});
    expect(widgetTogglesNeedingApp(locked.read), contains(QuickToggle.mode));
    expect(stopped, isNot(contains(QuickToggle.bypassApps)));
    expect(stopped, isNot(contains(QuickToggle.ipv6)));

    // terms not agreed to yet are asked in the app
    final fresh = await containerWith({});
    expect(widgetTogglesNeedingApp(fresh.read), contains(QuickToggle.extraSecurity));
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
