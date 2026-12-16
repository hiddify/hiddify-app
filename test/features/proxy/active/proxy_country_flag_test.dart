import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/proxy/active/ip_widget.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

// A proxy out in Germany, in through Iran: by default its flag is Germany's, with Iran's in a
// bubble over it; the split flag stays a choice of its own.
void main() {
  final relay = OutboundInfo(
    tag: 'relay',
    ipinfo: IpInfo(ip: '198.51.100.7', countryCode: 'DE'),
    serverIpinfo: IpInfo(ip: '203.0.113.5', countryCode: 'IR'),
  );

  final bubbleFinder = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter.runtimeType.toString() == '_SpeechBubble',
  );

  Future<void> show(WidgetTester tester, ProxyFlag mode, {TextDirection direction = TextDirection.ltr}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [translationsProvider.overrideWith((ref) => AppLocale.en.build())],
        child: MaterialApp(
          home: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: Center(
                child: Consumer(
                  builder: (context, ref, _) => ref.watch(translationsProvider).hasValue
                      ? proxyCountryFlag(relay.flagCountries(mode), size: 40)
                      : const SizedBox(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the bubble: the exit flag, the server in a bubble over it', (tester) async {
    await show(tester, ProxyFlag.bubble);
    expect(find.byType(BubbleCountryFlag), findsOneWidget);
    expect(find.byType(SplitCountryFlag), findsNothing);
    expect(find.bySemanticsLabel('Exit country: DE, Server country: IR'), findsOneWidget);
    // the bubble stays inside the flag's box
    final box = tester.getRect(find.byType(BubbleCountryFlag));
    final bubble = tester.getRect(
      bubbleFinder,
    );
    expect(box.contains(bubble.topLeft) && box.contains(bubble.bottomRight - const Offset(.01, .01)), isTrue);
    expect(bubble.left, box.left);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the bubble sits on the start side in a right-to-left text', (tester) async {
    await show(tester, ProxyFlag.bubble, direction: TextDirection.rtl);
    final box = tester.getRect(find.byType(BubbleCountryFlag));
    final bubble = tester.getRect(
      bubbleFinder,
    );
    expect(bubble.right, box.right);
    expect(tester.takeException(), isNull);
  });

  testWidgets('both keeps the split flag', (tester) async {
    await show(tester, ProxyFlag.both);
    expect(find.byType(SplitCountryFlag), findsOneWidget);
    expect(find.byType(BubbleCountryFlag), findsNothing);
  });
}
