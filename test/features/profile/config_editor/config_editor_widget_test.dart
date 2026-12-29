import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/profile/config_editor/config_editor_data.dart';
import 'package:hiddify/features/profile/config_editor/model/config_schema.dart';
import 'package:hiddify/features/profile/config_editor/model/field_docs.dart';
import 'package:hiddify/features/profile/config_editor/pages/protocol_picker_page.dart';
import 'package:hiddify/features/profile/config_editor/pages/proxy_editor_page.dart';
import 'package:hiddify/features/profile/config_editor/pages/proxy_wizard_page.dart';
import 'package:hiddify/features/profile/config_editor/widgets/config_editor.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final data = ConfigEditorData(
    ConfigSchema.decode(File('assets/config_editor/config_schema.json').readAsStringSync()),
    FieldDocs.decode(File('assets/config_editor/config_field_docs.json').readAsStringSync()),
  );

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          configEditorDataProvider.overrideWith((ref) => data),
        ],
        child: MaterialApp(scaffoldMessengerKey: appScaffoldMessengerKey, home: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  const config = {
    'outbounds': [
      {
        'type': 'vless',
        'tag': 'my-vless',
        'server': '1.2.3.4',
        'server_port': 443,
        'uuid': 'bf000d23-0752-40b4-affe-68f7707a9661',
        'tls': {
          'enabled': true,
          'server_name': 'example.com',
          'utls': {'enabled': true, 'fingerprint': 'chrome'},
          'reality': {'enabled': true, 'public_key': 'abc', 'short_id': '01'},
        },
        'transport': {
          'type': 'ws',
          'path': '/ws',
          'headers': {'Host': 'example.com'},
        },
        'tcp_fast_open': true,
        'some_unknown_option': 1,
      },
      {'type': 'socks', 'tag': 'plain', 'server': '5.6.7.8', 'server_port': 1080},
    ],
    'endpoints': [
      {
        'type': 'wireguard',
        'tag': 'wg',
        'address': ['10.0.0.2/32'],
        'private_key': 'x',
        'peers': [
          {
            'address': '9.9.9.9',
            'port': 51820,
            'public_key': 'y',
            'allowed_ips': ['0.0.0.0/0'],
          },
        ],
      },
    ],
  };

  testWidgets('marks the proxies the filter of the profile leaves out, and keeps them in the config', (tester) async {
    String? changed;
    const numbered = {
      'outbounds': [
        {'type': 'socks', 'tag': 'Days left: 30 § 0', 'server': '127.0.0.1', 'server_port': 80},
        {'type': 'shadowsocks', 'tag': 'Main § 1', 'server': '1.2.3.4', 'server_port': 443, 'method': 'aes-128-gcm'},
      ],
    };
    Future<void> show(UserOverride? userOverride) => pump(
      tester,
      Scaffold(
        body: ConfigEditor(json: jsonEncode(numbered), userOverride: userOverride, onChanged: (v) => changed = v),
      ),
    );

    await show(null);
    expect(find.text('Filtered out'), findsNothing);
    // the names are shown without the numbers that keep the tags apart
    expect(find.text('Days left: 30'), findsOneWidget);
    expect(find.text('Main'), findsOneWidget);

    // the filter as it is typed, before a save
    await show(const UserOverride(dropNames: ['days']));
    expect(find.text('Filtered out'), findsOneWidget);
    expect(find.textContaining('Filtered out: 1 of 2.'), findsOneWidget);
    expect(find.text('Days left: 30'), findsOneWidget);

    await show(const UserOverride(keepNames: ['nothing']));
    expect(find.text('Filtered out'), findsNothing);
    expect(find.text('The filter leaves no proxy, so all of them are used.'), findsOneWidget);

    // a change of another proxy keeps the one left out, with its whole tag
    await show(const UserOverride(dropNames: ['days']));
    await tester.tap(find.byType(PopupMenuButton<VoidCallback>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate'));
    await tester.pumpAndSettle();
    expect(changed, contains('Days left: 30 § 0'));
  });

  testWidgets('lists the proxies with their summaries, and edits as JSON stays reachable', (tester) async {
    String? changed;
    await pump(
      tester,
      Scaffold(
        body: ConfigEditor(json: jsonEncode(config), onChanged: (v) => changed = v),
      ),
    );
    expect(find.text('my-vless'), findsOneWidget);
    expect(find.text('VLESS · WS · REALITY'), findsOneWidget);
    expect(find.text('1.2.3.4:443'), findsOneWidget);
    expect(find.text('wg'), findsOneWidget);
    expect(find.text('9.9.9.9:51820'), findsOneWidget);
    expect(find.text('Endpoints'), findsOneWidget);
    expect(find.byIcon(Icons.lock_open_rounded), findsOneWidget); // the SOCKS proxy

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate'));
    await tester.pumpAndSettle();
    expect(find.text('my-vless-2'), findsOneWidget);
    expect(changed, contains('my-vless-2'));
  });

  testWidgets('removing the proxy another one connects through says so, and its undo puts it back', (tester) async {
    String? changed;
    const chained = {
      'outbounds': [
        {'type': 'socks', 'tag': 'hop', 'server': '1.1.1.1', 'server_port': 1},
        {'type': 'socks', 'tag': 'last', 'server': '2.2.2.2', 'server_port': 2, 'detour': 'hop'},
      ],
    };
    await pump(tester, Scaffold(body: ConfigEditor(json: jsonEncode(chained), onChanged: (v) => changed = v)));
    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(changed, isNot(contains('hop')));
    expect(find.text('Removed hop. Proxies that connected through it now connect directly.'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect((jsonDecode(changed!) as Map)['outbounds'], chained['outbounds']);
  });

  testWidgets('a field with the wrong kind of value is an error under the JSON, not a broken page', (tester) async {
    await pump(
      tester,
      const ProxyEditorPage(kind: ConfigItemKind.outbound, item: {'type': 'socks', 'tag': 'a'}, otherTags: []),
    );
    await tester.tap(find.byIcon(Icons.data_object_rounded));
    await tester.pumpAndSettle();
    for (final (text, field) in [
      ('{"type": "socks", "tag": 5}', 'tag'),
      ('{"type": "socks", "tag": "a", "tls": true}', 'tls'),
    ]) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('$field: Not a valid value.'), findsOneWidget);
    }
  });

  testWidgets("a protected profile's proxies can not be shared from the editor", (tester) async {
    Future<void> openMenu(bool canShare) async {
      await pump(
        tester,
        Scaffold(
          body: ConfigEditor(key: UniqueKey(), json: jsonEncode(config), canShare: canShare, onChanged: (_) {}),
        ),
      );
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
    }

    await openMenu(true);
    expect(find.byIcon(Icons.ios_share_rounded), findsOneWidget);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();

    await openMenu(false);
    expect(find.byIcon(Icons.ios_share_rounded), findsNothing);
    expect(find.text('Duplicate'), findsOneWidget);
  });

  testWidgets('shows the empty state', (tester) async {
    await pump(tester, Scaffold(body: ConfigEditor(json: '{"outbounds":[]}', onChanged: (_) {})));
    expect(find.text('No proxies yet'), findsOneWidget);
  });

  testWidgets('"Add proxy" offers the clipboard and the manual setup, which opens the protocol picker', (tester) async {
    await pump(tester, Scaffold(body: ConfigEditor(json: jsonEncode(config), onChanged: (_) {})));
    await tester.tap(find.text('Add proxy'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('add_proxy_clipboard')), findsOneWidget);
    // the tests run on a desktop, where there is no camera to scan with
    expect(find.byKey(const ValueKey('add_proxy_qr')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('add_proxy_manual')));
    await tester.pumpAndSettle();
    expect(find.text('Pick the protocol your server uses.'), findsOneWidget);
  });

  testWidgets('edits a VLESS proxy in a form built from the schema', (tester) async {
    Map<String, dynamic>? result;
    await pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await ProxyEditorPage.open(
              context,
              kind: ConfigItemKind.outbound,
              item: (config['outbounds']! as List).first as Map<String, dynamic>,
              otherTags: const ['plain', 'wg'],
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Learn more'), findsOneWidget);
    // the server field is the first text field after the tag
    await tester.enterText(find.widgetWithText(TextField, '1.2.3.4'), '4.3.2.1');
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('/ws'), 300, scrollable: list);
    expect(find.text('example.com'), findsWidgets);
    await tester.scrollUntilVisible(find.text('some_unknown_option'), 300, scrollable: list);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(result?['server'], '4.3.2.1');
    expect(result?['transport'], {'type': 'ws', 'path': '/ws', 'headers': {'Host': 'example.com'}});
  });

  testWidgets('renders every protocol the picker offers without errors', (tester) async {
    for (final kind in ConfigItemKind.values) {
      final protocols = kind == ConfigItemKind.outbound ? data.schema.outbounds : data.schema.endpoints;
      for (final type in protocols.keys) {
        await pump(
          tester,
          ProxyEditorPage(kind: kind, item: {'type': type, 'tag': type}, otherTags: const []),
        );
        expect(tester.takeException(), isNull, reason: type);
      }
    }
  });

  testWidgets('the picker lists the protocols by group', (tester) async {
    await pump(tester, ProtocolPickerPage(data: data));
    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('VLESS'), findsOneWidget);
    await tester.enterText(find.byType(SearchBar), 'wire');
    await tester.pumpAndSettle();
    expect(find.text('VLESS'), findsNothing);
    expect(find.text('WireGuard'), findsWidgets);
  });

  testWidgets('the wizard makes a VLESS draft with WebSocket and REALITY', (tester) async {
    Map<String, dynamic>? draft;
    await pump(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => draft = await ProxyWizardPage.open(
              context,
              kind: ConfigItemKind.outbound,
              type: 'vless',
              tags: const ['vless'],
              data: data,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 5'), findsOneWidget);
    // the default name is taken, so it is numbered
    expect(find.widgetWithText(TextField, 'vless-2'), findsOneWidget);

    // Next without a server stays on the step
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 5'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'example.com');
    await tester.enterText(fields.at(2), '443');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 5'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'bf000d23-0752-40b4-affe-68f7707a9661');
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Step 3 of 5'), findsOneWidget);
    await tester.tap(find.text('WS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Step 4 of 5'), findsOneWidget);
    await tester.tap(find.text('REALITY'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(find.text('VLESS · WS · REALITY'), findsOneWidget);
    await tester.tap(find.text('Create draft'));
    await tester.pumpAndSettle();
    expect(draft?['tag'], 'vless-2');
    expect(draft?['server'], 'example.com');
    expect(draft?['server_port'], 443);
    expect(draft?['transport'], {'type': 'ws'});
    expect((draft?['tls'] as Map)['reality'], {'enabled': true});
    expect(((draft?['tls'] as Map)['utls'] as Map)['fingerprint'], 'chrome');
  });

  // 'uTLS is required by reality client'
  test('REALITY keeps uTLS, with the fingerprint of Chrome when none is picked', () {
    Map<String, dynamic> tls(Map<String, dynamic> utls, {required bool reality}) =>
        withUsedUtls({
              'type': 'vless',
              'tls': {
                'enabled': true,
                'utls': utls,
                if (reality) 'reality': {'enabled': true},
              },
            })['tls']
            as Map<String, dynamic>;
    expect(tls({'enabled': true}, reality: true)['utls'], {'enabled': true, 'fingerprint': 'chrome'});
    expect(tls({'enabled': true, 'fingerprint': 'firefox'}, reality: true)['utls'], {
      'enabled': true,
      'fingerprint': 'firefox',
    });
    expect(tls({'enabled': true}, reality: false).containsKey('utls'), isFalse);
  });

  // the core refuses uTLS for QUIC and naive, and a proxy of the wizard never connected
  for (final (type, takes) in [('hysteria2', false), ('tuic', false), ('naive', false), ('trojan', true)]) {
    testWidgets('the wizard offers a fingerprint for $type: $takes, and adds none by itself', (tester) async {
      Map<String, dynamic>? draft;
      await pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => draft = await ProxyWizardPage.open(
                context,
                kind: ConfigItemKind.outbound,
                type: type,
                tags: const [],
                data: data,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'example.com');
      await tester.enterText(find.byType(TextField).at(2), '443');
      var offered = false;
      for (var i = 0; i < 6 && find.text('Create draft').evaluate().isEmpty; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        for (final field in find.byType(TextField).evaluate().toList()) {
          final widget = field.widget as TextField;
          if (find.text('Create draft').evaluate().isEmpty && (widget.controller?.text.isEmpty ?? false) && i == 0) {
            await tester.enterText(find.byWidget(widget), 'secret');
          }
        }
        await tester.pumpAndSettle();
        final tls = find.text('TLS');
        if (type == 'trojan' && tls.evaluate().isNotEmpty) {
          await tester.tap(tls.first);
          await tester.pumpAndSettle();
        }
        offered |= find.byKey(const ValueKey('tls.utls.fingerprint')).evaluate().isNotEmpty;
      }
      await tester.tap(find.text('Create draft'));
      await tester.pumpAndSettle();
      expect(offered, takes);
      expect((draft?['tls'] as Map)['enabled'], true);
      expect((draft?['tls'] as Map).containsKey('utls'), false);
    });
  }

  // their TLS has no `enabled` and no `utls`, and the core refuses a config with an unknown field (#3102)
  for (final (type, steps) in [('openconnect', 3), ('openvpn-client', 2), ('masque', 3)]) {
    testWidgets('the wizard has no security step for $type, which is always in TLS', (tester) async {
      Map<String, dynamic>? draft;
      await pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => draft = await ProxyWizardPage.open(
                context,
                kind: type == 'masque' ? ConfigItemKind.outbound : ConfigItemKind.endpoint,
                type: type,
                tags: const [],
                data: data,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of $steps'), findsOneWidget);
      if (type != 'openconnect') return;
      await tester.enterText(find.byType(TextField).at(1), 'vpn.example.com');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Login group'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'alice');
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create draft'));
      await tester.pumpAndSettle();
      expect(draft, isNotNull);
      expect(draft!.containsKey('tls'), isFalse);
      expect(draft!['username'], 'alice');
    });
  }

  testWidgets('a repeated proxy is marked; which ones run is not set here', (tester) async {
    final copy = {...(config['outbounds']! as List<dynamic>)[0] as Map<String, dynamic>, 'tag': 'my-vless copy'};
    final json = jsonEncode({
      ...config,
      'outbounds': [...config['outbounds']! as List<dynamic>, copy],
    });
    await pump(tester, Scaffold(body: ConfigEditor(json: json, onChanged: (_) {})));
    expect(find.byTooltip('Same as “my-vless”'), findsOneWidget);
    expect(find.byTooltip('Filter proxies'), findsNothing);
    expect(find.byIcon(Icons.cleaning_services_outlined), findsNothing);
  });

  // the first proxy, through its menu
  Future<void> removeFirst(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
  }

  testWidgets('the undo of a removed proxy brings it back, and closes by itself', (tester) async {
    await pump(tester, Scaffold(body: ConfigEditor(json: jsonEncode(config), onChanged: (_) {})));
    await removeFirst(tester);
    expect(find.text('my-vless'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('my-vless'), findsOneWidget);

    await removeFirst(tester);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    expect(find.text('my-vless'), findsNothing);
  });

  testWidgets('an undo pressed after the editor is gone changes nothing', (tester) async {
    var changes = 0;
    late StateSetter rebuild;
    var open = true;
    await pump(
      tester,
      Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return open ? ConfigEditor(json: jsonEncode(config), onChanged: (_) => changes++) : const SizedBox();
          },
        ),
      ),
    );
    await removeFirst(tester);
    expect(changes, 1);
    rebuild(() => open = false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(changes, 1);
  });

  testWidgets('on a phone, the search field takes the row so the typed text is visible (#2997)', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final many = {
      'outbounds': [
        for (var i = 0; i < 6; i++) {'type': 'socks', 'tag': 'p$i', 'server': '5.6.7.$i', 'server_port': 1080},
      ],
    };
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          translationsProvider.overrideWith((ref) => AppLocale.en.buildSync()),
          configEditorDataProvider.overrideWith((ref) => data),
        ],
        child: MaterialApp(
          home: Scaffold(body: ConfigEditor(json: jsonEncode(many), onChanged: (_) {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add proxy'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'p3');
    await tester.pumpAndSettle();

    expect(find.text('Add proxy'), findsNothing);
    expect(tester.getSize(find.byType(TextField)).width, greaterThan(200));
    expect(find.text('p3'), findsWidgets);
    expect(find.text('p1'), findsNothing);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Add proxy'), findsOneWidget);
    expect(find.text('p1'), findsOneWidget);
  });

  testWidgets('an open search can be closed after removals left few proxies (#3034)', (tester) async {
    final five = {
      'outbounds': [
        for (var i = 0; i < 5; i++) {'type': 'socks', 'tag': 'p$i', 'server': '5.6.7.$i', 'server_port': 1080},
      ],
    };
    await pump(tester, Scaffold(body: ConfigEditor(json: jsonEncode(five), onChanged: (_) {})));
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('p0'), findsNothing);
    expect(find.text('Add proxy'), findsNothing);

    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Add proxy'), findsOneWidget);
  });

  // a Save that failed closed the search to show the error, and the list stayed filtered
  testWidgets('a search the page closes filters the list no more', (tester) async {
    final searching = ValueNotifier(false);
    addTearDown(searching.dispose);
    final many = {
      'outbounds': [
        for (var i = 0; i < 6; i++) {'type': 'socks', 'tag': 'p$i', 'server': '5.6.7.$i', 'server_port': 1080},
      ],
    };
    await pump(
      tester,
      Scaffold(body: ConfigEditor(json: jsonEncode(many), onChanged: (_) {}, searching: searching)),
    );
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'p3');
    await tester.pumpAndSettle();
    expect(find.text('p1'), findsNothing);
    searching.value = false;
    await tester.pumpAndSettle();
    expect(find.text('p1'), findsOneWidget);
  });
}
