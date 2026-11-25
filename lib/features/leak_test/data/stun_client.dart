import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:hiddify/features/leak_test/data/socks_udp.dart';

export 'package:hiddify/features/leak_test/data/socks_udp.dart' show LocalSocks;

/// The public address a STUN server sees this device's UDP come from: the address a browser's
/// WebRTC hands to every site that asks, whatever proxy its web pages go through.
///
/// Only the binding request of RFC 5389 is sent, with no attributes; the answer's
/// XOR-MAPPED-ADDRESS (or, from an old server, MAPPED-ADDRESS) is the address.
class StunClient {
  const StunClient({this.timeout = const Duration(seconds: 4)});

  /// For one server, retransmissions included.
  final Duration timeout;

  /// The servers browsers are most often given; one answer is enough.
  static const servers = [(host: 'stun.l.google.com', port: 19302), (host: 'stun.cloudflare.com', port: 3478)];

  /// Where a lookup of [servers] gives no address of the family: a VPN that carries IPv4 alone
  /// may answer no AAAA, while the device's own IPv6 still reaches the internet around it.
  static final _v6Fallback = [
    (address: InternetAddress('2001:4860:4864:5:8000::1'), port: 19302),
    (address: InternetAddress('2606:4700:49::'), port: 3478),
  ];

  static const _magicCookie = 0x2112A442;

  /// The public address of [family], or null when no server answered: the network or the proxy
  /// does not carry UDP of that family.
  ///
  /// With [socks], the requests go through the local proxy's SOCKS5 UDP relay instead of the
  /// device's own network: on Android the app itself is left out of its VPN, so only the local
  /// proxy takes it through the core.
  Future<InternetAddress?> publicAddress(InternetAddressType family, {LocalSocks? socks}) async {
    final targets = <({InternetAddress address, int port})>[];
    for (final server in servers) {
      try {
        final found = await InternetAddress.lookup(server.host, type: family).timeout(timeout);
        targets.addAll(found.take(1).map((a) => (address: a, port: server.port)));
      } catch (_) {
        // tried with the next server, or the fallback
      }
    }
    if (family == InternetAddressType.IPv6) targets.addAll(_v6Fallback);
    if (targets.isEmpty) return null;

    // all at once: the first answer wins
    final answers = targets.map(
      (target) => socks == null ? _bind(target.address, target.port) : _viaSocks(socks, target.address, target.port),
    );
    final completer = Completer<InternetAddress?>();
    var pending = targets.length;
    for (final answer in answers) {
      unawaited(
        answer.then((address) {
          pending--;
          if (completer.isCompleted) return;
          if (address != null || pending == 0) completer.complete(address);
        }),
      );
    }
    return completer.future;
  }

  Future<InternetAddress?> _bind(InternetAddress server, int port) async {
    RawDatagramSocket? socket;
    try {
      socket = await RawDatagramSocket.bind(
        server.type == InternetAddressType.IPv6 ? InternetAddress.anyIPv6 : InternetAddress.anyIPv4,
        0,
      );
      final random = Random.secure();
      final transaction = Uint8List.fromList(List.generate(12, (_) => random.nextInt(256)));
      final request = BytesBuilder()
        ..add([0x00, 0x01, 0x00, 0x00]) // binding request, no attributes
        ..add(_u32(_magicCookie))
        ..add(transaction);
      final packet = request.toBytes();

      final answer = Completer<InternetAddress?>();
      final subscription = socket.listen((event) {
        if (event != RawSocketEvent.read) return;
        final datagram = socket!.receive();
        if (datagram == null || answer.isCompleted) return;
        final address = parseBindingResponse(datagram.data, transaction);
        if (address != null) answer.complete(address);
      });

      // a lost packet is sent again, at 0, 0.5, 1.5 and 3.5 s as RFC 5389 doubles its wait
      final deadline = DateTime.now().add(timeout);
      var wait = const Duration(milliseconds: 500);
      try {
        while (!answer.isCompleted && DateTime.now().isBefore(deadline)) {
          try {
            socket.send(packet, server, port);
          } on SocketException {
            // no route for the family: nothing will answer
            return null;
          }
          final left = deadline.difference(DateTime.now());
          await Future.any([answer.future, Future<void>.delayed(wait < left ? wait : left)]);
          wait *= 2;
        }
        return answer.isCompleted ? await answer.future : null;
      } finally {
        await subscription.cancel();
      }
    } catch (_) {
      return null;
    } finally {
      socket?.close();
    }
  }

  /// One binding request through the local proxy's UDP relay.
  Future<InternetAddress?> _viaSocks(LocalSocks socks, InternetAddress server, int port) {
    final random = Random.secure();
    final transaction = Uint8List.fromList(List.generate(12, (_) => random.nextInt(256)));
    final request = Uint8List.fromList([0x00, 0x01, 0x00, 0x00, ..._u32(_magicCookie), ...transaction]);
    return socksUdpExchange(
      socks,
      server,
      port,
      request,
      (reply) => parseBindingResponse(reply, transaction),
      timeout: timeout,
    );
  }

  static List<int> _u32(int value) => [value >> 24 & 0xff, value >> 16 & 0xff, value >> 8 & 0xff, value & 0xff];

  /// The address in a binding success response to [transaction], or null for anything else.
  static InternetAddress? parseBindingResponse(Uint8List data, Uint8List transaction) {
    if (data.length < 20) return null;
    final view = ByteData.sublistView(data);
    if (view.getUint16(0) != 0x0101) return null; // binding success response
    if (view.getUint32(4) != _magicCookie) return null;
    for (var i = 0; i < 12; i++) {
      if (data[8 + i] != transaction[i]) return null;
    }
    final end = min(20 + view.getUint16(2), data.length);
    InternetAddress? mapped;
    var offset = 20;
    while (offset + 4 <= end) {
      final type = view.getUint16(offset);
      final length = view.getUint16(offset + 2);
      final value = offset + 4;
      if (value + length > end) break;
      if (type == 0x0020) {
        final address = _readAddress(data, value, length, xor: transaction);
        if (address != null) return address;
      } else if (type == 0x0001) {
        mapped ??= _readAddress(data, value, length);
      }
      offset = value + ((length + 3) & ~3); // attributes are padded to 4 bytes
    }
    return mapped;
  }

  static InternetAddress? _readAddress(Uint8List data, int offset, int length, {Uint8List? xor}) {
    if (length < 8) return null;
    final family = data[offset + 1];
    final size = switch (family) {
      0x01 => 4,
      0x02 => 16,
      _ => 0,
    };
    if (size == 0 || length < 4 + size) return null;
    final key = [..._u32(_magicCookie), ...?xor];
    final bytes = Uint8List(size);
    for (var i = 0; i < size; i++) {
      final byte = data[offset + 4 + i];
      bytes[i] = xor == null ? byte : byte ^ key[i];
    }
    return InternetAddress.fromRawAddress(bytes);
  }
}
