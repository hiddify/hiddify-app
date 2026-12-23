import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/features/profile/data/subscription_identity.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // the panel ignores an x-hwid outside this pattern, as if none was sent
  final remnawave = RegExp(r'^[a-zA-Z0-9=-]{10,64}$');

  test('a new device id is random each time, and one the settings take', () {
    final ids = {for (var i = 0; i < 100; i++) newHwid()};
    expect(ids, hasLength(100));
    for (final id in ids) {
      expect(isValidHwid(id), isTrue);
    }
    expect(newHwid(random: Random(1)), newHwid(random: Random(1)));
  });

  test('each host is sent a device id of its own, the same on every request', () {
    const base = 'UE42LJXu4DbiCaBvQk7Zp2Lw';
    final a = hwidForHost(base, 'sub.a.example');
    expect(a, matches(remnawave));
    expect(hwidForHost(base, 'sub.a.example'), a);
    expect(hwidForHost(base, 'SUB.A.example'), a, reason: 'a host is the same in any case');
    expect(hwidForHost(base, 'a.example'), isNot(a), reason: 'a subdomain is a host of its own');
    expect(hwidForHost(base, 'sub.b.example'), isNot(a));
    expect(hwidForHost('another base', 'sub.a.example'), isNot(a), reason: 'a reset changes them all');
  });

  test('the headers of a request carry the device id of its host', () {
    const identity = SubscriptionIdentity(userAgent: 'Custom/2', hwidBase: 'UE42LJXu4DbiCaBv');
    expect(identity.headersFor(' https://Panel.example:2096/sub/abc?x=1 '), {
      'x-hwid': hwidForHost('UE42LJXu4DbiCaBv', 'panel.example'),
    });
    expect(const SubscriptionIdentity(userAgent: 'Custom/2').headersFor('https://panel.example/sub'), isEmpty);
  });

  test('with a different id per provider off, the device id is sent as the user set it, to every host', () {
    const identity = SubscriptionIdentity(userAgent: 'Custom/2', hwidBase: 'another-app-hwid', hwidPerHost: false);
    expect(identity.headersFor('https://a.example/sub'), {'x-hwid': 'another-app-hwid'});
    expect(identity.headersFor('https://b.example/sub'), {'x-hwid': 'another-app-hwid'});
  });

  test('a device id or user agent that would break the header is refused', () {
    expect(isValidHwid(''), isFalse);
    expect(isValidHwid('abc def'), isFalse);
    expect(isValidHwid('abc\r\nx-other: 1'), isFalse);
    expect(isValidHwid('a' * (maxSubscriptionHeaderLength + 1)), isFalse);
    expect(isValidHwid('0f1e2d3c4b5a6978'), isTrue);

    expect(isValidUserAgent(''), isTrue, reason: 'empty is the app user agent');
    expect(isValidUserAgent('a\nb'), isFalse);
    expect(isValidUserAgent('é'), isFalse);
    for (final userAgent in commonUserAgents) {
      expect(isValidUserAgent(userAgent), isTrue, reason: userAgent);
    }
  });

  group('the other clients a subscription is asked for as (hiddify-app#3030)', () {
    Future<SubscriptionIdentity> identity(Map<String, Object> stored) async {
      SharedPreferences.setMockInitialValues(stored);
      final preferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWith((ref) => preferences),
          appInfoProvider.overrideWith(_AppInfo.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sharedPreferencesProvider.future);
      await container.read(appInfoProvider.future);
      return container.read(subscriptionIdentityProvider);
    }

    test('are sent with the user agent of the app, with a device id or without', () async {
      for (final sendHwid in [true, false]) {
        final sent = await identity({'subscription_send_hwid': sendHwid});
        expect(sent.userAgent, startsWith('HiddifyNext/'));
        expect(sent.otherUserAgents, fallbackUserAgents);
        expect(sent.hwidBase != null, sendHwid);
      }
      expect(commonUserAgents, containsAll(fallbackUserAgents));
    });

    test('are none when the user chose the user agent', () async {
      final sent = await identity({'subscription_user_agent': 'Custom/2'});
      expect(sent.userAgent, 'Custom/2');
      expect(sent.otherUserAgents, isEmpty);
    });
  });
}

class _AppInfo extends AppInfo {
  @override
  Future<AppInfoEntity> build() async => const AppInfoEntity(
    name: 'Hiddify',
    version: '1.0.0',
    buildNumber: '1',
    release: Release.general,
    operatingSystem: 'linux',
    operatingSystemVersion: '1',
    environment: Environment.dev,
  );
}
