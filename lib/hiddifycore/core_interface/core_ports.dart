import 'dart:convert';
import 'dart:io';

import 'package:hiddify/utils/custom_loggers.dart';
import 'package:meta/meta.dart';

final _logger = infraLogger('CorePorts');

/// The ports of the gRPC servers of the app's cores (hiddify-app#2625). Each has its usual port
/// (17078 for the app's core, 17079 for the VPN or proxy engine, ...), used while it is free. When
/// another program holds it (another copy of Hiddify, an app built on hiddify-core, anything that
/// took the port), the system chooses a free one, instead of the core failing to start or the app
/// talking to a core that is not its own.
///
/// The core binds the port itself a moment later. A program that takes the port in between makes
/// that bind fail, and the core reports it: nothing here hides that.
abstract final class CorePorts {
  /// [preferred] while nothing on this host listens on it, else a free port the system chooses.
  static Future<int> pick(int preferred) async {
    if (await isFree(preferred)) return preferred;
    final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = socket.port;
    await socket.close();
    _logger.info('port $preferred is taken by another program; using $port');
    return port;
  }

  /// Whether a server can listen on [port] of the loopback address.
  static Future<bool> isFree(int port) async {
    try {
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
      await socket.close();
      return true;
    } on SocketException {
      return false;
    }
  }

  /// The port of a `host:port` address (`[::1]:port` too), or null without one.
  static int? portOf(String address) {
    final colon = address.lastIndexOf(':');
    if (colon < 0) return null;
    return int.tryParse(address.substring(colon + 1));
  }
}

/// The ports of the two cores of Android and iOS, kept in `<base dir>/grpc_ports.json`: both
/// outlive the Flutter engine that chose them. The app's core lives as long as the app's process
/// (on Android also while only the VPN service keeps it), the VPN's core as long as the VPN (on iOS
/// in the Network Extension, which reads [back] from this file when the system starts it).
class MobileCorePorts {
  MobileCorePorts._(this._file, {required this.front, required this.frontPid, required this.back});

  static const defaultFront = 17078;
  static const defaultBack = 17079;
  static const fileName = 'grpc_ports.json';

  final File _file;

  /// The port of the app's core.
  int front;

  /// The process that set the app's core up on [front]: an open [front] in another process is not
  /// this app's core.
  int? frontPid;

  /// The port of the VPN's core.
  int back;

  static Future<MobileCorePorts> load(Directory baseDir) async {
    final file = File('${baseDir.path}/$fileName');
    var front = defaultFront;
    int? frontPid;
    var back = defaultBack;
    try {
      if (await file.exists()) {
        final json = jsonDecode(await file.readAsString());
        if (json is Map) {
          front = _validPort(json['front']) ?? front;
          frontPid = json['frontPid'] is int ? json['frontPid'] as int : null;
          back = _validPort(json['back']) ?? back;
        }
      }
    } catch (e) {
      // a broken file: the usual ports, and the next save writes it again
      _logger.warning('$fileName unreadable: $e');
    }
    return MobileCorePorts._(file, front: front, frontPid: frontPid, back: back);
  }

  static int? _validPort(Object? value) => value is int && value > 0 && value < 65536 ? value : null;

  /// Whether this process set the app's core up on [front].
  bool get frontIsOurs => frontPid == pid;

  @visibleForTesting
  File get file => _file;

  /// Writes the ports down. Not written, this launch still uses them; the next one starts from the
  /// usual ports again, and moves off a taken one again.
  Future<void> save() async {
    try {
      final tmp = File('${_file.path}.tmp');
      await tmp.writeAsString(jsonEncode({'front': front, 'frontPid': frontPid, 'back': back}), flush: true);
      await tmp.rename(_file.path);
    } on FileSystemException catch (e) {
      _logger.warning('$fileName not written: $e');
    }
  }
}
