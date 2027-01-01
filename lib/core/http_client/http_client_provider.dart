import 'package:flutter/foundation.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/http_client/dio_http_client.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/connection_proxy.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'http_client_provider.g.dart';

/// The secret the core's local port asks for with the current settings ([localPortSecret]); the
/// kill switch keeps VPN mode whatever the service mode says.
final localPortSecretProvider = Provider<String>((ref) {
  final mode = ref.watch(ConfigOptions.killSwitch) ? ServiceMode.tun : ref.watch(ConfigOptions.serviceMode);
  return localPortSecret(
    mixedPort: ref.watch(ConfigOptions.mixedPort),
    allowConnectionFromLan: ref.watch(ConfigOptions.allowConnectionFromLan) && ref.watch(ConfigOptions.panelSocks),
    lanSharingPort: ref.watch(ConfigOptions.lanSharingPort),
    lanSharingPassword: ref.watch(ConfigOptions.lanSharingPassword),
    localProxyAuth: ref.watch(ConfigOptions.localProxyAuth),
    systemProxy: mode == ServiceMode.systemProxy,
  );
});

@Riverpod(keepAlive: true)
DioHttpClient httpClient(Ref ref) {
  final client = DioHttpClient(
    timeout: const Duration(seconds: 15),
    userAgent: ref.watch(appInfoProvider).requireValue.userAgent,
    debug: kDebugMode,
  );

  ref.listen(ConfigOptions.mixedPort, (_, next) => client.setProxyPort(next), fireImmediately: true);
  // also when LAN sharing has the local port's number: the core then always asks for the secret
  ref.listen(localPortSecretProvider, (_, next) => client.secret = next, fireImmediately: true);
  return client;
}
