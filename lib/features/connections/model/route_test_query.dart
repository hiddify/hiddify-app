/// What a route test asks: the connection as a program would open it.
class RouteTestQuery {
  const RouteTestQuery({this.target = '', this.address = '', this.process = '', this.port = 0, this.network = 'tcp'});

  /// A domain, an IP address, host:port or a link.
  final String target;

  /// The IP address of [target], used instead of asking DNS; what is tested when [target] is empty.
  final String address;

  /// The program the connection comes from, for the rules by app: a process name or path, or an
  /// Android package name. None when empty.
  final String process;

  /// 0: the one [target] names, else 443.
  final int port;

  /// `tcp` or `udp`.
  final String network;

  bool get isEmpty => target.isEmpty && address.isEmpty;

  RouteTestQuery copyWith({String? target, String? address, String? process, int? port, String? network}) =>
      RouteTestQuery(
        target: target?.trim() ?? this.target,
        address: address?.trim() ?? this.address,
        process: process?.trim() ?? this.process,
        port: port ?? this.port,
        network: network ?? this.network,
      );

  @override
  bool operator ==(Object other) =>
      other is RouteTestQuery &&
      other.target == target &&
      other.address == address &&
      other.process == process &&
      other.port == port &&
      other.network == network;

  @override
  int get hashCode => Object.hash(target, address, process, port, network);
}
