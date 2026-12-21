import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/filternet/data/filternet_report_server.dart';

void main() {
  late Directory dir;
  late File file;
  late FilternetReportServer server;
  late HttpClient client;

  const sampleHtml = '<html><body><h1>FilterNet Report</h1></body></html>';

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('filternet_report_server');
    file = File('${dir.path}/report.html')..writeAsStringSync(sampleHtml);
    server = await FilternetReportServer.start(file);
    client = HttpClient();
  });

  tearDown(() async {
    client.close(force: true);
    await server.close();
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
  });

  test('binds only to loopback IPv4 with a secret path', () {
    final url = server.url;
    expect(url.scheme, 'http');
    expect(url.host, InternetAddress.loopbackIPv4.address);
    expect(url.port, greaterThan(0));
    expect(url.pathSegments, hasLength(2));
    expect(url.pathSegments[1], 'report.html');
  });

  test('serves the HTML report inline with security headers', () async {
    final response = await (await client.getUrl(server.url)).close();
    expect(response.statusCode, HttpStatus.ok);
    expect(response.headers.contentType?.mimeType, 'text/html');
    expect(response.headers.value('content-disposition'), isNull);
    expect(response.headers.value(HttpHeaders.cacheControlHeader), 'no-store');
    expect(response.headers.value('x-content-type-options'), 'nosniff');
    expect(response.headers.value('referrer-policy'), 'no-referrer');
    final body = await response.fold<List<int>>([], (all, chunk) => all..addAll(chunk));
    expect(String.fromCharCodes(body), sampleHtml);
  });

  test('responds to HEAD with content length and no body', () async {
    final request = await client.openUrl('HEAD', server.url);
    final response = await request.close();
    expect(response.statusCode, HttpStatus.ok);
    expect(response.headers.contentLength, file.lengthSync());
    final body = await response.fold<List<int>>([], (all, chunk) => all..addAll(chunk));
    expect(body, isEmpty);
  });

  test('rejects invalid paths with 404', () async {
    final url = server.url;
    final token = url.pathSegments[0];
    for (final path in ['/', '/report.html', '/wrong-token/report.html', '/$token/other.html']) {
      final response = await (await client.getUrl(url.replace(path: path))).close();
      expect(response.statusCode, HttpStatus.notFound, reason: path);
      await response.drain<void>();
    }
  });

  test('rejects requests naming another host with 404', () async {
    final request = await client.getUrl(server.url);
    request.headers.host = 'attacker.example';
    final response = await request.close();
    expect(response.statusCode, HttpStatus.notFound);
    await response.drain<void>();
  });

  test('rejects non-GET and non-HEAD methods with 405', () async {
    final request = await client.postUrl(server.url);
    final response = await request.close();
    expect(response.statusCode, HttpStatus.methodNotAllowed);
    expect(response.headers.value(HttpHeaders.allowHeader), 'GET, HEAD');
    await response.drain<void>();
  });

  test('returns 404 after the report file is deleted', () async {
    file.deleteSync();
    final response = await (await client.getUrl(server.url)).close();
    expect(response.statusCode, HttpStatus.notFound);
    await response.drain<void>();
  });
}
