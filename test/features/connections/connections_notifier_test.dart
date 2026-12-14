import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/connections/notifier/connections_notifier.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';

void main() {
  final connection = Connection(
    id: '1',
    network: 'tcp',
    host: 'www.Example.com',
    destination: '10.0.0.1:443',
    process: r'C:\Program Files\Browser\browser.exe',
    rule: 'domain_suffix=[ir] => route(direct)',
    protocol: 'tls',
    chain: ['select', 'lowest', 'proxy-de'],
  );

  group('connectionMatches', () {
    test('an empty filter shows everything', () {
      expect(connectionMatches(connection, ''), isTrue);
      expect(connectionMatches(connection, '   '), isTrue);
    });

    test('matches the site, program, rule, protocol and proxies, whatever the case', () {
      for (final query in ['example.COM', 'browser.exe', 'route(direct)', 'TLS', 'proxy-de', '10.0.0.1']) {
        expect(connectionMatches(connection, query), isTrue, reason: query);
      }
    });

    test('leaves out what does not match', () {
      expect(connectionMatches(connection, 'netflix'), isFalse);
    });
  });

  test('displayTag drops the hidden part of a tag', () {
    expect(displayTag('direct §hide§'), 'direct');
    expect(displayTag('proxy-de'), 'proxy-de');
  });

  test('programName keeps the file name of a path, and a package name as it is', () {
    expect(programName(r'C:\Program Files\Browser\browser.exe'), 'browser.exe');
    expect(programName('/usr/lib/firefox/firefox'), 'firefox');
    expect(programName('org.example.app'), 'org.example.app');
    expect(programName(''), '');
  });
}
