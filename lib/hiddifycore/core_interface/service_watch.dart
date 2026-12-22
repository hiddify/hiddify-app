import 'dart:io';

/// Tells a VPN service that is gone from one that is only slow to answer.
///
/// Both look the same to a call that times out: a busy computer, one waking from sleep, or an app
/// whose own isolate is held up leaves an answer waiting for seconds while the service carries the
/// traffic, and stopping it then ends a VPN that works. The operating system knows the difference:
/// the port of a process that ended refuses the connection, the port of a slow one takes it.
class ServiceWatch {
  /// Refused checks in a row before the service counts as gone.
  static const goneAfter = 2;

  /// Unanswered checks in a row, of 5 seconds and more each, before a service that still holds its
  /// port counts as hung: about a minute. Checks, not a time: the time also passes in sleep.
  static const hungAfter = 10;

  /// "Connection refused" of Linux, macOS and Windows (ERROR_CONNECTION_REFUSED, WSAECONNREFUSED).
  static const _refusedCodes = {111, 61, 1225, 10061};

  int _refused = 0;
  int _unanswered = 0;

  void answered() => _refused = _unanswered = 0;

  /// A check got no answer; [portOpen] says whether the service's port still takes connections.
  /// Returns why the service is lost, or null while it is not.
  String? missed({required bool portOpen}) {
    if (portOpen) {
      _refused = 0;
      return ++_unanswered >= hungAfter ? 'The VPN service stopped answering.' : null;
    }
    return ++_refused >= goneAfter ? 'The VPN service stopped unexpectedly.' : null;
  }

  /// Whether [port] of this computer takes connections: false only when the system refuses one.
  static Future<bool> portOpen(int port) async {
    try {
      final socket = await Socket.connect('127.0.0.1', port, timeout: const Duration(seconds: 5));
      socket.destroy();
      return true;
    } on SocketException catch (error) {
      // anything else (no free local port, no buffers, a timeout) says nothing of the service
      return !_refusedCodes.contains(error.osError?.errorCode);
    }
  }
}
