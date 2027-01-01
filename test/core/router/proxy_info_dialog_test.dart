import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/preferences_provider.dart';
import 'package:hiddify/core/router/dialog/widgets/proxy_info_dialog.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoProxies extends ProxiesOverviewNotifier {
  @override
  Stream<OutboundGroup?> build() => Stream.value(null);
}

// no profile: the dialog reads the active one for keep top, which would open the database
class _NoProfile extends ActiveProfile {
  @override
  Stream<ProfileEntity?> build() => Stream.value(null);
}

class _NoMainOutbounds extends MainOutboundsNotifier {
  @override
  Stream<OutboundGroupList> build() => const Stream.empty();
}

/// The core's list with [hop] as the chain hop.
class _WithHop extends MainOutboundsNotifier {
  _WithHop(this.hop);
  final OutboundInfo hop;

  @override
  Stream<OutboundGroupList> build() => Stream.value(OutboundGroupList(chainHop: hop));
}

final _psiphonHop = OutboundInfo(tag: 'psiphon-hop', tagDisplay: 'Psiphon', type: 'Psiphon', urlTestDelay: 300);

void main() {
  Future<Translations> show(
    WidgetTester tester,
    OutboundInfo proxy, {
    OutboundInfo? hop,
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final container = ProviderContainer(
      overrides: [
        translationsProvider.overrideWith((ref) => AppLocale.en.build()),
        proxiesOverviewNotifierProvider.overrideWith(_NoProxies.new),
        mainOutboundsNotifierProvider.overrideWith(hop == null ? _NoMainOutbounds.new : () => _WithHop(hop)),
        activeProfileProvider.overrideWith(_NoProfile.new),
      ],
    );
    addTearDown(container.dispose);
    await container.read(sharedPreferencesProvider.future);
    final t = await container.read(translationsProvider.future);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: ProxyInfoDialog(outboundInfo: proxy)),
          ),
        ),
      ),
    );
    await tester.pump();
    return t;
  }

  testWidgets('a failed proxy says why', (tester) async {
    const reason = 'connect MASQUE tunnel: CONNECT-IP: 403 Forbidden';
    final t = await show(
      tester,
      OutboundInfo(tag: 'WARP-MASQUE', tagDisplay: 'WARP-MASQUE', status: Status.FAILED, error: reason),
    );
    expect(find.text(t.dialogs.proxyInfo.error), findsOneWidget);
    expect(find.text(reason), findsOneWidget);
    expect(find.text(t.dialogs.proxyInfo.realityRejected), findsNothing);
  });

  // #3201: a field of the link that could not be read is told, also when the proxy works without it
  testWidgets('each field that could not be read is listed under the errors', (tester) async {
    final fields = [
      FieldError(name: 'fm', reason: "invalid character 'h'"),
      FieldError(name: 'dialMode', reason: 'unsupported mode tfo'),
    ];
    final t = await show(tester, OutboundInfo(tag: 'a', tagDisplay: 'a', urlTestDelay: 120, fieldErrors: fields));
    expect(find.text(t.dialogs.proxyInfo.errors), findsOneWidget);
    expect(find.text(t.dialogs.proxyInfo.error), findsNothing, reason: 'nothing failed');
    for (final field in fields) {
      expect(find.text(field.name), findsOneWidget);
      expect(find.text(field.reason), findsOneWidget);
    }
    expect(find.text(t.dialogs.proxyInfo.fieldNotRead), findsNWidgets(2));
  });

  testWidgets('why it failed is listed with them', (tester) async {
    final t = await show(
      tester,
      OutboundInfo(
        tag: 'a',
        tagDisplay: 'a',
        urlTestDelay: 65535,
        error: 'timeout',
        fieldErrors: [FieldError(name: 'fm', reason: 'cut short')],
      ),
    );
    expect(find.text(t.dialogs.proxyInfo.errors), findsOneWidget);
    expect(find.text(t.dialogs.proxyInfo.error), findsOneWidget);
    expect(find.text('timeout'), findsOneWidget);
    expect(find.text('cut short'), findsOneWidget);
  });

  testWidgets('a proxy with nothing wrong has no errors', (tester) async {
    final t = await show(tester, OutboundInfo(tag: 'a', tagDisplay: 'a', urlTestDelay: 120));
    expect(find.text(t.dialogs.proxyInfo.errors), findsNothing);
  });

  // #2729: the core's words for a REALITY server that did not accept the client read as a
  // certificate problem; a translated line says what to do
  testWidgets('a rejected REALITY proxy says to get the link again', (tester) async {
    const reason =
        'open connection to 192.0.2.1:443 using outbound/vless[proxy]: reality: the server did not accept this '
        'client and answered as its camouflage site: check the public key, short id and server name of the link, '
        'and the device clock: x509: certificate is valid for other.example.net, not www.example.com';
    final t = await show(tester, OutboundInfo(tag: 'proxy', tagDisplay: 'proxy', status: Status.FAILED, error: reason));
    expect(find.text(t.dialogs.proxyInfo.realityRejected), findsOneWidget);
    expect(find.text(reason), findsOneWidget, reason: "the core's own words stay");
  });

  // #3215: the Psiphon server's refusal read as a fault of the proxy or the tunnel
  testWidgets('a proxy whose server Psiphon does not reach says what to change', (tester) async {
    const reason =
        'psiphon is connected, but its server could not or would not connect to this destination: '
        'ssh: rejected: administratively prohibited';
    final t = await show(tester, OutboundInfo(tag: 'proxy', tagDisplay: 'proxy', urlTestDelay: 65535, error: reason));
    expect(find.text(t.dialogs.proxyInfo.psiphonRefused), findsOneWidget);
    expect(find.text(reason), findsOneWidget, reason: "the core's own words stay");
  });

  testWidgets('a Psiphon without a tunnel does not say so', (tester) async {
    final t = await show(
      tester,
      OutboundInfo(tag: 'proxy', tagDisplay: 'proxy', urlTestDelay: 65535, error: 'psiphon: no active tunnels'),
    );
    expect(find.text(t.dialogs.proxyInfo.psiphonRefused), findsNothing);
  });

  testWidgets('a proxy that works has no failure box', (tester) async {
    final t = await show(tester, OutboundInfo(tag: 'proxy', tagDisplay: 'proxy', urlTestDelay: 120));
    expect(find.text(t.dialogs.proxyInfo.error), findsNothing);
  });

  testWidgets('the Psiphon unblocker hop offers to change its country', (tester) async {
    final t = await show(
      tester,
      _psiphonHop,
      hop: _psiphonHop,
      prefs: {'chain-status': 'unblocker', 'unblocker-mode': 'psiphon'},
    );
    expect(find.text(t.dialogs.proxyInfo.changeCountry), findsOneWidget);
  });

  testWidgets('the Psiphon extra security hop offers to change its country', (tester) async {
    final t = await show(
      tester,
      _psiphonHop,
      hop: _psiphonHop,
      prefs: {'chain-status': 'extraSecurity', 'extra-security-mode': 'psiphon'},
    );
    expect(find.text(t.dialogs.proxyInfo.changeCountry), findsOneWidget);
  });

  testWidgets('a WARP hop does not offer a country', (tester) async {
    final t = await show(
      tester,
      _psiphonHop,
      hop: _psiphonHop,
      prefs: {'chain-status': 'unblocker', 'unblocker-mode': 'warp'},
    );
    expect(find.text(t.dialogs.proxyInfo.changeCountry), findsNothing);
  });

  testWidgets('a proxy that is not the hop does not offer a country', (tester) async {
    final t = await show(
      tester,
      OutboundInfo(tag: 'proxy', tagDisplay: 'proxy'),
      hop: _psiphonHop,
      prefs: {'chain-status': 'unblocker', 'unblocker-mode': 'psiphon'},
    );
    expect(find.text(t.dialogs.proxyInfo.changeCountry), findsNothing);
  });

  // #2855: four labelled buttons did not fit a phone, and the dialog stacked them in a column
  testWidgets('on a phone the proxy\'s actions and Close share one row', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final t = await show(tester, OutboundInfo(tag: 'proxy', tagDisplay: 'proxy', type: 'VLESS', urlTestDelay: 120));
    final close = tester.getCenter(find.text(t.common.close)).dy;
    for (final icon in const [Icons.fact_check_outlined, Icons.edit_rounded, Icons.ios_share_rounded]) {
      expect(find.byIcon(icon), findsOneWidget);
      expect(tester.getCenter(find.byIcon(icon)).dy, moreOrLessEquals(close, epsilon: 1), reason: '$icon');
    }
  });
}
