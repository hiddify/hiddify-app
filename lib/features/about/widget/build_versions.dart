import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The version and commit of the core the app runs, as the core reports them; null when the core
/// could not be asked (an older core has no GetCoreVersion).
final coreVersionProvider = FutureProvider.autoDispose<CoreVersionResponse?>((ref) async {
  final result = await ref.read(hiddifyCoreServiceProvider).getCoreVersion().run();
  return result.toNullable();
});

/// Two lines under the app's version: the commit the app was built from, and the core's version
/// and commit, so a tester can tell exactly which build runs.
class BuildVersions extends ConsumerWidget {
  const BuildVersions({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final style = Theme.of(context).textTheme.bodySmall;
    final unknown = t.common.unknown;
    final appCommit = Environment.commit.isEmpty ? unknown : Environment.commit;
    final core = ref.watch(coreVersionProvider);
    final coreText = switch (core) {
      AsyncData(value: final v?) =>
        "${v.version.isEmpty ? unknown : v.version} (${v.commit.isEmpty ? unknown : v.commit})",
      AsyncLoading() => "…",
      _ => unknown,
    };
    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("${t.pages.about.appCommit} $appCommit", style: style),
          Text("${t.pages.about.coreVersion} $coreText", style: style),
        ],
      ),
    );
  }
}
