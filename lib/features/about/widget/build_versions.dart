import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/utils/uri_utils.dart';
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
    final coreVersion = switch (core) {
      AsyncData(value: final v?) => v.version.isEmpty ? unknown : v.version,
      AsyncLoading() => "…",
      _ => unknown,
    };
    final coreCommit = switch (core) {
      AsyncData(value: final v?) => v.commit.isEmpty ? unknown : v.commit,
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _line(context, "${t.pages.about.appCommit} ", null, appCommit, _appRepo, style, date: Environment.commitDate),
        _line(context, "${t.pages.about.coreVersion} $coreVersion ", "(", coreCommit, _coreRepo, style),
      ],
    );
  }

  static const _appRepo = "https://github.com/hiddify/hiddify-app/tree/";
  static const _coreRepo = "https://github.com/hiddify/hiddify-core/tree/";

  /// A commit hash that opens the repository at that commit on GitHub; "unknown" or empty stays plain text.
  Widget _line(BuildContext context, String label, String? open, String? commit, String repo, TextStyle? style, {String? date}) {
    // "-dirty" marks uncommitted changes in the build tree; the commit itself is the part before it
    final hash = commit?.split("-").first ?? "";
    final linkable = RegExp(r'^[0-9a-f]{7,40}$').hasMatch(hash);
    final link = style?.copyWith(color: Theme.of(context).colorScheme.primary, decoration: TextDecoration.underline);
    return Wrap(
      children: [
        Text(label, style: style),
        if (open != null) Text(open, style: style),
        if (commit != null && linkable)
          InkWell(
            onTap: () => UriUtils.tryLaunch(Uri.parse("$repo$hash")),
            child: Text(commit, style: link),
          )
        else if (commit != null)
          Text(commit, style: style),
        if (open != null && commit != null) Text(")", style: style),
        if (date != null && date.isNotEmpty) Text("  $date", style: style),
      ],
    );
  }
}
