import 'dart:async';

import 'package:grpc/grpc_web.dart';
import 'package:hiddify/core/model/directories.dart';
import 'package:hiddify/hiddifycore/core_interface/core_interface.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore_service.pbgrpc.dart';

/// The browser's core: the hiddify-core that served this page (`HiddifyCli grpcweb --web-root`),
/// reached by grpc-web at the page's own address. It was set up when it started, so [setup] only
/// opens the channel; it runs as a proxy (a browser has no VPN of its own).
class CoreInterfaceWeb extends CoreInterface {
  GrpcWebClientChannel? _channel;

  /// The origin that served the page: the core.
  static Uri get coreAddress => Uri(scheme: Uri.base.scheme, host: Uri.base.host, port: Uri.base.port);

  @override
  Future<String> setup(Directories directories, bool debug, int mode) async {
    final previous = _channel;
    _channel = GrpcWebClientChannel.xhr(coreAddress);
    fgClient = CoreClient(_channel!);
    bgClient = fgClient;
    unawaited(previous?.shutdown());
    return '';
  }

  @override
  Future<void> dispose() async {
    await _channel?.shutdown();
    _channel = null;
  }
}
