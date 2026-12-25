import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/proxy/data/proxy_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'proxy_data_providers.g.dart';

@Riverpod(keepAlive: true)
ProxyRepository proxyRepository(Ref ref) {
  return ProxyRepositoryImpl(
    singbox: ref.watch(hiddifyCoreServiceProvider),
    rememberPick: (groupTag, outboundTag) => ref.read(Preferences.selectedProxies.notifier).update({
      ...ref.read(Preferences.selectedProxies),
      groupTag: outboundTag,
    }),
  );
}
