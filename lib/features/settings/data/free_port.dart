import 'dart:math';

import 'package:hiddify/hiddifycore/core_interface/core_ports.dart';

/// A random port for a listener of the app's: above the ports the app uses by default (12334…,
/// 16756, 17078…18021), and below the range systems take the ports of outgoing connections from
/// (49152 and up, 32768 and up on Linux). Windows reserves parts of that range for itself at every
/// start (Hyper-V, WinNAT), so a port the system chooses can be refused after the next restart.
int randomAppPort() => 20000 + Random.secure().nextInt(12000);

/// A [randomAppPort] that a server can listen on now and that is none of [except], or null when
/// every one tried is taken.
Future<int?> findFreePort({
  Set<int> except = const {},
  Future<bool> Function(int port) isFree = CorePorts.isFree,
  int Function() nextPort = randomAppPort,
}) async {
  for (var i = 0; i < 8; i++) {
    final candidate = nextPort();
    if (!except.contains(candidate) && await isFree(candidate)) return candidate;
  }
  return null;
}
