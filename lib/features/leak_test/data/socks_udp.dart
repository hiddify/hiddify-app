import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// The local proxy's port, and the secret it asks for, empty for none.
class LocalSocks {
  const LocalSocks({required this.port, this.secret = '', this.user = 'hiddify'});
  final int port;
  final String secret;
  final String user;
}

/// Sends [payload] to [server]:[port] through a SOCKS5 UDP ASSOCIATE of [socks] (RFC 1928), with
/// its username and password (RFC 1929) when it asks for them, and returns what [accept] makes of
/// the first reply it takes, or null when none came in [timeout]. A lost packet is sent again at
/// 0, 0.5, 1.5 and 3.5 s.
Future<T?> socksUdpExchange<T extends Object>(
  LocalSocks socks,
  InternetAddress server,
  int port,
  Uint8List payload,
  T? Function(Uint8List reply) accept, {
  Duration timeout = const Duration(seconds: 4),
}) async {
  Socket? control;
  RawDatagramSocket? udp;
  try {
    control = await Socket.connect(InternetAddress.loopbackIPv4, socks.port, timeout: timeout);
    final replies = StreamIterator(control);
    final buffer = <int>[];
    Future<List<int>> read(int count) async {
      while (buffer.length < count) {
        if (!await replies.moveNext().timeout(timeout)) throw const SocketException('socks: closed');
        buffer.addAll(replies.current);
      }
      final out = buffer.sublist(0, count);
      buffer.removeRange(0, count);
      return out;
    }

    final auth = socks.secret.isNotEmpty;
    control.add([0x05, 0x01, if (auth) 0x02 else 0x00]);
    final method = await read(2);
    if (method[1] == 0x02) {
      final user = socks.user.codeUnits;
      final pass = socks.secret.codeUnits;
      control.add([0x01, user.length, ...user, pass.length, ...pass]);
      if ((await read(2))[1] != 0x00) return null;
    } else if (method[1] != 0x00) {
      return null;
    }

    udp = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
    control.add([0x05, 0x03, 0x00, 0x01, 127, 0, 0, 1, udp.port >> 8, udp.port & 0xff]);
    final head = await read(4);
    if (head[1] != 0x00) return null;
    final size = switch (head[3]) {
      0x01 => 4,
      0x04 => 16,
      0x03 => (await read(1))[0],
      _ => throw const SocketException('socks: bad address'),
    };
    final bound = await read(size + 2);
    final relayPort = bound[size] << 8 | bound[size + 1];
    // a relay on every address answers on the loopback
    final relay = head[3] == 0x01 && !bound.take(4).every((b) => b == 0)
        ? InternetAddress.fromRawAddress(Uint8List.fromList(bound.sublist(0, 4)))
        : InternetAddress.loopbackIPv4;

    final packet = Uint8List.fromList([
      0x00, 0x00, 0x00, // reserved, no fragment
      if (server.type == InternetAddressType.IPv6) 0x04 else 0x01,
      ...server.rawAddress,
      port >> 8,
      port & 0xff,
      ...payload,
    ]);

    final answer = Completer<T?>();
    final socket = udp;
    final subscription = socket.listen((event) {
      if (event != RawSocketEvent.read || answer.isCompleted) return;
      final datagram = socket.receive();
      if (datagram == null || datagram.data.length < 10) return;
      final data = datagram.data;
      final skip = switch (data[3]) {
        0x01 => 4,
        0x04 => 16,
        0x03 => 1 + data[4],
        _ => -1,
      };
      if (skip < 0 || data.length < 6 + skip) return;
      final value = accept(Uint8List.sublistView(data, 6 + skip));
      if (value != null) answer.complete(value);
    });
    try {
      final deadline = DateTime.now().add(timeout);
      var wait = const Duration(milliseconds: 500);
      while (!answer.isCompleted && DateTime.now().isBefore(deadline)) {
        socket.send(packet, relay, relayPort);
        final left = deadline.difference(DateTime.now());
        await Future.any([answer.future, Future<void>.delayed(wait < left ? wait : left)]);
        wait *= 2;
      }
      return answer.isCompleted ? await answer.future : null;
    } finally {
      await subscription.cancel();
      await replies.cancel();
    }
  } catch (_) {
    return null;
  } finally {
    udp?.close();
    control?.destroy();
  }
}
