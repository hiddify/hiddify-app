import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/app_info_entity.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/adaptive_layout/my_adaptive_layout.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/deep_linking/my_app_links.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/features/home/widget/home_page.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/features/panel/overview/panel_page.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_modal.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rule_notifier.dart';
import 'package:hiddify/features/route_rules/notifier/rules_notifier.dart';
import 'package:hiddify/features/route_rules/overview/rule_page.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/config/route_rule.pb.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// each on its side of 600 px, and big enough for the test font, whose letters are wider than any real one's
const _phone = Size(590, 915);
const _rotated = Size(800, 915);

/// A rotated phone or a resized window: other routes, but nothing that was open may close.
void main() {
  late StreamController<bool> hasProfile;
  late ProviderContainer container;

  Future<GoRouter> open(WidgetTester tester, Size size, {bool? anyProfile = true}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({'intro_completed': true});
    hasProfile = StreamController<bool>.broadcast();
    addTearDown(hasProfile.close);
    GoRouterNotifer.rConfig.value = loadingConfig;
    container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
        appInfoProvider.overrideWith(_AppInfo.new),
        myAppLinksProvider.overrideWith((ref) => const Stream.empty()),
        activeProfileProvider.overrideWith(_NoActiveProfile.new),
        profilesNotifierProvider.overrideWith(_Profiles.new),
        hasAnyProfileProvider.overrideWith((ref) async* {
          if (anyProfile != null) yield anyProfile;
          yield* hasProfile.stream;
        }),
        profileLockProvider.overrideWith((ref, profile) => Future.value(ProfileLock.open)),
        panelUsersNotifierProvider.overrideWith(_People.new),
        panelStatusProvider.overrideWith((ref) async => PanelStatusResponse()),
        rulesNotifierProvider.overrideWith(_Rules.new),
        ruleNotifierProvider(1).overrideWith(_EditedRule.new),
        isRuleEditedProvider(1).overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);
    await container.read(appInfoProvider.future);
    await container.read(translationsProvider.future);
    await container.read(sharedPreferencesProvider.future);
    await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const _App()));
    await _frames(tester);
    return container.read(goRouterNotiferProvider);
  }

  Future<void> resize(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    await _frames(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<MyAdaptiveLayout>(find.byType(MyAdaptiveLayout)).isMobileBreakpoint,
      size.width < 600,
      reason: 'the layout follows the width',
    );
  }

  String location(GoRouter router) => router.routerDelegate.currentConfiguration.uri.toString();

  testWidgets('a dialog stays open, and still answers', (tester) async {
    await open(tester, _phone);
    String? answer;
    unawaited(
      container.read(dialogNotifierProvider.notifier).show<String>(const _Question()).then((value) => answer = value),
    );
    await _frames(tester);
    await tester.enterText(find.byType(TextField), 'code');
    final home = tester.element(find.byType(HomePage, skipOffstage: false));

    await resize(tester, _rotated);
    expect(find.byType(_Question), findsOneWidget);
    expect(find.text('code'), findsOneWidget);
    expect(answer, isNull);
    expect(home.mounted, isTrue, reason: 'the page under it stays too');

    await resize(tester, _phone);
    await tester.tap(find.text('answer'));
    await _frames(tester);
    expect(find.byType(_Question), findsNothing);
    expect(answer, 'yes');
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('a bottom sheet stays open', (tester) async {
    await open(tester, _phone);
    unawaited(container.read(bottomSheetsNotifierProvider.notifier).showProfilesOverview());
    await _frames(tester);
    await resize(tester, _rotated);
    expect(find.byType(ProfilesModal), findsOneWidget);
    await resize(tester, _phone);
    expect(find.byType(ProfilesModal), findsOneWidget);
  });

  testWidgets('Edit in the profiles sheet closes the sheet, also after the window became wider', (tester) async {
    await _ignoringErrors(() async {
      final router = await open(tester, _phone);
      unawaited(container.read(bottomSheetsNotifierProvider.notifier).showProfilesOverview());
      await _frames(tester);
      tester.view.physicalSize = _rotated;
      await _frames(tester);
      final sheet = find.byType(ProfilesModal);
      await tester.tap(find.descendant(of: sheet, matching: find.byKey(const ValueKey('menu'))));
      await _frames(tester);
      await tester.tap(find.text(container.read(translationsProvider).requireValue.common.edit));
      await _frames(tester);
      expect(sheet, findsNothing);
      expect(location(router), '/profiles/profile-details/p');
    });
  });

  testWidgets('the internal panel is in the side menu while it is on, and stays open as it moves', (tester) async {
    await _ignoringErrors(() async {
      final router = await open(tester, _rotated);
      final rail = find.descendant(of: find.byType(NavigationRail), matching: find.byIcon(Icons.wifi_tethering_rounded));
      router.goNamed('panel');
      await _frames(tester);
      expect(location(router), '/settings/advanced/panel');
      expect(rail, findsNothing);

      final panel = container.read(ConfigOptions.allowConnectionFromLan.notifier);
      await panel.update(true);
      await _frames(tester);
      expect(location(router), '/panel');
      expect(rail, findsOneWidget);
      expect(find.byType(PanelPage), findsOneWidget);

      tester.view.physicalSize = _phone;
      await _frames(tester);
      expect(location(router), '/settings/advanced/panel');
      expect(find.byType(PanelPage), findsOneWidget);
      tester.view.physicalSize = _rotated;
      await _frames(tester);

      await panel.update(false);
      await _frames(tester);
      expect(location(router), '/settings/advanced/panel');
      expect(rail, findsNothing);
    });
  });

  testWidgets('the internal panel opens to the internet once an address is given', (tester) async {
    await _ignoringErrors(() async {
      final router = await open(tester, _phone);
      await container.read(ConfigOptions.allowConnectionFromLan.notifier).update(true);
      router.goNamed('panel');
      await _frames(tester);
      final text = container.read(translationsProvider).requireValue.pages.settings.panel;
      final page = tester.element(find.byType(PanelPage));
      await tester.tap(find.text(text.internetHint));
      await _frames(tester);
      expect(page.mounted, isTrue, reason: 'the page under the dialog stays');
      await tester.enterText(find.byType(TextField), 'home.example.com');
      await _frames(tester);
      await tester.tap(find.byType(FilledButton).last);
      await _frames(tester);
      expect(container.read(ConfigOptions.panelHost), 'home.example.com');
      expect(container.read(ConfigOptions.panelInternet), isTrue);
      expect(find.textContaining('home.example.com'), findsOneWidget);
    });
  });

  testWidgets('a page pushed over the shell stays open', (tester) async {
    await open(tester, _rotated);
    unawaited(rootNavKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => const _Question())));
    await _frames(tester);
    tester.view.physicalSize = _phone;
    await _frames(tester);
    expect(find.byType(_Question), findsOneWidget);
    tester.view.physicalSize = _rotated;
    await _frames(tester);
    expect(find.byType(_Question), findsOneWidget);
  });

  testWidgets('a dialog stays open when the first profile is added and the last deleted', (tester) async {
    await open(tester, _rotated, anyProfile: false);
    unawaited(container.read(dialogNotifierProvider.notifier).show<String>(const _Question()));
    await _frames(tester);
    for (final any in [true, false]) {
      hasProfile.add(any);
      await _frames(tester);
      expect(tester.widget<MyAdaptiveLayout>(find.byType(MyAdaptiveLayout)).showProfilesAction, any);
      expect(find.byType(_Question), findsOneWidget);
    }
  });

  testWidgets('a dialog stays open when the profiles are not read yet', (tester) async {
    await open(tester, _phone, anyProfile: null);
    unawaited(container.read(dialogNotifierProvider.notifier).show<String>(const _Question()));
    await _frames(tester);
    await resize(tester, _rotated);
    expect(find.byType(_Question), findsOneWidget);
  });

  // the pages that are elsewhere in the other layout, with a dialog over them
  for (final (phone, wide) in [
    ('/home', '/home'),
    ('/home/connections', '/connections'),
    ('/home/profile-details/a%2Fb', '/profiles/profile-details/a%2Fb'),
    ('/settings/general', '/settings/general'),
    ('/settings/logs', '/logs'),
    ('/settings/about', '/about'),
  ]) {
    testWidgets('$phone on a phone is $wide on a wider window', (tester) async {
      await _ignoringErrors(() async {
        final router = await open(tester, _phone);
        router.go(phone);
        await _frames(tester);
        unawaited(container.read(dialogNotifierProvider.notifier).show<String>(const _Question()));
        await _frames(tester);
        for (final (size, expected) in [(_rotated, wide), (_phone, phone)]) {
          tester.view.physicalSize = size;
          await _frames(tester);
          expect(location(router), expected);
          expect(find.byType(_Question), findsOneWidget);
        }
      });
    });
  }

  testWidgets('the profiles page, which a phone does not have, becomes home', (tester) async {
    final router = await open(tester, _rotated);
    router.go('/profiles');
    await _frames(tester);
    await resize(tester, _phone);
    expect(location(router), '/home');
  });

  testWidgets('an edited rule is saved when its page is left, not when the layout changes', (tester) async {
    final router = await open(tester, _phone);
    router.go('/settings/routing-options/rule/1');
    await _frames(tester);
    final rule = container.read(ruleNotifierProvider(1).notifier) as _EditedRule;
    final page = tester.element(find.byType(RulePage));

    await resize(tester, _rotated);
    expect(rule.saves, 0);
    expect(page.mounted, isTrue);

    router.go('/home');
    await _frames(tester);
    expect(rule.saves, 1);
  });
}

/// Enough frames for the routes and the transitions; the pages have endless animations.
Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// For the pages that read the core, the files or the database, which are not here: only the routes are tested.
Future<void> _ignoringErrors(Future<void> Function() body) async {
  final onError = FlutterError.onError;
  final builder = ErrorWidget.builder;
  FlutterError.onError = (_) {};
  ErrorWidget.builder = (_) => const SizedBox();
  try {
    await body();
  } finally {
    FlutterError.onError = onError;
    ErrorWidget.builder = builder;
  }
}

/// What `App` does for the router: it tells the breakpoint after the frame that has the new size.
class _App extends ConsumerWidget {
  const _App();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = Breakpoint(context).activeBreakpoint;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(activeBreakpointNotifierProvider.notifier).update(active),
    );
    return MaterialApp.router(routerConfig: ref.watch(goRouterNotiferProvider));
  }
}

class _Question extends StatelessWidget {
  const _Question();

  @override
  Widget build(BuildContext context) => AlertDialog(
    content: const TextField(),
    actions: [TextButton(onPressed: () => Navigator.of(context).pop('yes'), child: const Text('answer'))],
  );
}

class _Rules extends RulesNotifier {
  @override
  List<Rule> build() => [Rule(listOrder: 1, name: 'rule', enabled: true)];
}

class _EditedRule extends RuleNotifier {
  int saves = 0;

  @override
  Rule build(int? listOrder) => Rule(listOrder: 1, name: 'rule', enabled: true);

  @override
  Future<void> save() async => saves++;
}

class _Profiles extends ProfilesNotifier {
  @override
  Stream<List<ProfileEntity>> build() =>
      Stream.value([ProfileEntity.local(id: 'p', active: false, name: 'my profile', lastUpdate: DateTime(2026))]);
}

class _NoActiveProfile extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(null);
}

class _AppInfo extends AppInfo {
  @override
  Future<AppInfoEntity> build() async => const AppInfoEntity(
    name: 'Hiddify',
    version: '6.0.0',
    buildNumber: '1',
    release: Release.general,
    operatingSystem: 'android',
    operatingSystemVersion: '12',
    environment: Environment.dev,
  );
}

class _People extends PanelUsersNotifier {
  @override
  Future<List<SingboxPanelUser>> build() async => const [];
}
