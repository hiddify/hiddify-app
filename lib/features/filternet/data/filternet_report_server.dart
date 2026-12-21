import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

class FilternetReportServer {
  FilternetReportServer._(this._server, this._file, this._token);

  final HttpServer _server;
  final File _file;
  final String _token;

  static Future<FilternetReportServer> start(File file) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.autoCompress = false;
    server.idleTimeout = const Duration(seconds: 30);
    final report = FilternetReportServer._(server, file, _newToken());
    server.listen(report._handle, onError: (_) {});
    return report;
  }

  Uri get url => Uri(
    scheme: 'http',
    host: _server.address.address,
    port: _server.port,
    pathSegments: [_token, p.basename(_file.path)],
  );

  Future<void> close() async {
    await _server.close(force: true);
  }

  static String _newToken() {
    final random = Random.secure();
    return base64Url.encode(List.generate(18, (_) => random.nextInt(256)));
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final remote = request.connectionInfo?.remoteAddress;
      final segments = request.uri.pathSegments;
      final fileName = p.basename(_file.path);
      if (remote == null ||
          !remote.isLoopback ||
          request.headers.value(HttpHeaders.hostHeader)?.toLowerCase() != url.authority.toLowerCase() ||
          segments.length != 2 ||
          segments[0] != _token ||
          segments[1] != fileName) {
        return await _plain(response, HttpStatus.notFound, 'Not found');
      }
      if (request.method != 'GET' && request.method != 'HEAD') {
        response.headers.set(HttpHeaders.allowHeader, 'GET, HEAD');
        return await _plain(response, HttpStatus.methodNotAllowed, 'Method not allowed');
      }
      if (!await _file.exists()) {
        return await _plain(response, HttpStatus.notFound, 'Not found');
      }
      response.headers
        ..contentType = ContentType.html
        ..contentLength = await _file.length();
      _secure(response);
      if (request.method == 'HEAD') return await response.close();
      await response.addStream(_file.openRead());
      await response.close();
    } catch (_) {
      try {
        await _plain(response, HttpStatus.internalServerError, 'Error');
      } catch (_) {}
    }
  }

  Future<void> _plain(HttpResponse response, int status, String message) async {
    response.statusCode = status;
    response.headers.contentType = ContentType.text;
    _secure(response);
    response.write(message);
    await response.close();
  }

  static void _secure(HttpResponse response) {
    response.headers
      ..set(HttpHeaders.cacheControlHeader, 'no-store')
      ..set('X-Content-Type-Options', 'nosniff')
      ..set('Referrer-Policy', 'no-referrer');
  }
}
