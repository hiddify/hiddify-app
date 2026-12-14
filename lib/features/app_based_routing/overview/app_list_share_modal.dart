import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/features/app_based_routing/model/app_package_info.dart';
import 'package:hiddify/features/app_based_routing/overview/app_list_notifier.dart';
import 'package:hiddify/features/app_based_routing/overview/share_sheet_parts.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Shows exactly what Share sends and where, before anything leaves the app, built from the parts every platform's
/// share sheet uses: the apps you added and the auto picks you removed, each ticked by the user, then GitHub or the
/// issues bot in Telegram. Nothing starts ticked or picked: the user decides what goes, and where.
class AppListShareModal extends HookConsumerWidget {
  const AppListShareModal({super.key, required this.added, required this.removed, required this.apps});

  final List<String> added;
  final List<String> removed;
  final Map<String, AppPackageInfo> apps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final share = t.pages.settings.routing.appBasedRouting.share;
    final mode = ref.watch(Preferences.perAppProxyMode);
    final ticked = useState(<String>{});
    final opened = useState(<String>{});
    final where = useState<ShareDestination?>(null);
    // the bot was started from this sheet: step 1 is done
    final started = useState(false);
    // decoded at the screen's density, so the icons stay sharp
    final iconPx = (36 * MediaQuery.devicePixelRatioOf(context)).round();

    void toggle(Set<String> ids) => ticked.value = ids.every(ticked.value.contains)
        ? ({...ticked.value}..removeAll(ids))
        : {...ticked.value, ...ids};

    Widget group(String title, String note, List<String> pkgs) => ShareGroup(
      title: title,
      note: note,
      chosen: pkgs.where(ticked.value.contains).length,
      open: opened.value.contains(title),
      onOpen: () =>
          opened.value = opened.value.contains(title) ? ({...opened.value}..remove(title)) : {...opened.value, title},
      onTickAll: () => toggle({...pkgs}),
      rows: [
        for (final pkg in pkgs)
          ShareAppRow(
            leading: apps[pkg]?.icon == null
                ? const Icon(Icons.android_rounded)
                : Image.memory(apps[pkg]!.icon!, cacheWidth: iconPx, cacheHeight: iconPx),
            name: apps[pkg]?.name ?? pkg,
            detail: pkg,
            ticked: ticked.value.contains(pkg),
            onTick: () => toggle({pkg}),
          ),
      ],
    );

    final sendAdded = [...added.where(ticked.value.contains)];
    final sendRemoved = [...removed.where(ticked.value.contains)];
    final n = sendAdded.length + sendRemoved.length;
    AppList appList() => ref.read(appListProvider(mode).notifier);

    return ShareSheetFrame(
      title: share.title,
      intro: share.intro,
      sendTo: share.sendTo,
      groups: [
        if (added.isNotEmpty) group(share.addedGroup, share.addedNote, added),
        if (removed.isNotEmpty) group(share.removedGroup, share.removedNote, removed),
      ],
      destinations: ShareDestinations(
        chosen: where.value,
        onChoose: (d) => where.value = d,
        github: (share.github.title, share.github.note, share.github.account),
        telegram: (share.bot.title, share.bot.note, share.bot.account),
        githubAction: ShareAction(
          label: share.github.send(n: n),
          onPressed: n == 0
              ? null
              : () async {
                  final list = appList();
                  Navigator.of(context).pop();
                  await list.shareOnGithub(added: sendAdded, removed: sendRemoved);
                },
        ),
        telegramAction: ShareBotSteps(
          open: share.bot.start,
          send: share.bot.send(n: n),
          onOpen: () {
            started.value = true;
            appList().openIssuesBot();
          },
          opened: started.value,
          onSend: n == 0
              ? null
              : () => appList().shareWithBot(
                  added: sendAdded,
                  removed: sendRemoved,
                  names: {for (final MapEntry(:key, :value) in apps.entries) key: value.name},
                ),
        ),
      ),
    );
  }
}
