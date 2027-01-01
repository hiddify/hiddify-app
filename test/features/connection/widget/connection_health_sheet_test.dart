import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/widget/connection_health_sheet.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/connection_health.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _List extends MainOutboundsNotifier {
  _List(this.list);
  final OutboundGroupList list;

  @override
  Stream<OutboundGroupList> build() => Stream.value(list);
}

// no profile: reading the active one would open the database
class _NoProfile extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(null);
}

class _Card extends ActiveProxyCard {
  _Card(this.list);
  final OutboundGroupList list;

  @override
  ActiveProxyCardData? build() =>
      ActiveProxyCardData.from(list, chain: ChainStatus.unblocker, hopMode: ChainMode.psiphon);
}

void main() {
  Future<Translations> show(WidgetTester tester, String error) async {
    SharedPreferences.setMockInitialValues({'chain-status': 'unblocker', 'unblocker-mode': 'psiphon'});
    final list = OutboundGroupList(
      items: [
        OutboundGroup(tag: 'select', items: [OutboundInfo(tag: 'mine', urlTestDelay: 65535, error: error)]),
      ],
      chainHop: OutboundInfo(tag: 'psiphon', type: 'Psiphon', urlTestDelay: 90, status: Status.READY),
    );
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        mainOutboundsNotifierProvider.overrideWith(() => _List(list)),
        connectionHealthProvider.overrideWith(
          (ref) => ConnectionHealth.from(const NoAvailableProxies(), list, ChainStatus.unblocker),
        ),
        activeProfileProvider.overrideWith(_NoProfile.new),
        activeProxyCardProvider.overrideWith(() => _Card(list)),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    final t = await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ThemeData(extensions: const [ConnectionButtonTheme.light]),
          home: const Scaffold(body: ConnectionHealthSheet()),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return t;
  }

  // #3215: Psiphon was up with a green check, and the sheet only said that no server responds
  testWidgets('a server the Psiphon unblocker does not reach says so, and offers the change', (tester) async {
    final t = await show(
      tester,
      'psiphon is connected, but its server could not or would not connect to this destination: ssh: rejected',
    );
    expect(find.text(t.dialogs.proxyInfo.psiphonRefused), findsOneWidget);
    expect(find.text(t.connection.health.change), findsOneWidget);
  });

  testWidgets('a server that does not respond stays as it was', (tester) async {
    final t = await show(tester, 'timeout');
    expect(find.text(t.dialogs.proxyInfo.psiphonRefused), findsNothing);
    expect(find.text(t.connection.health.change), findsNothing);
  });
}
