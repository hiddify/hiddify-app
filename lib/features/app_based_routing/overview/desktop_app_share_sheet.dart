import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/directories/directories_provider.dart';
import 'package:hiddify/core/localization/locale_preferences.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_contribution.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/overview/app_list_notifier.dart';
import 'package:hiddify/features/app_based_routing/overview/desktop_app_tile.dart';
import 'package:hiddify/features/app_based_routing/overview/share_sheet_parts.dart';
import 'package:hiddify/utils/uri_utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Shows exactly what Share sends and where, built from the parts every platform's share sheet uses (Android's
/// too): the user's own apps, installed apps the list lacks, and edits to the list's apps, then GitHub or the issues
/// bot in Telegram. Nothing starts ticked or picked: the user decides what goes, and where.
///
/// On iOS the bot gets a file through the share sheet, as on Android, so the bot is started first; a computer copies
/// the list and opens the bot's chat to paste it in, one step.
class DesktopAppShareSheet extends HookConsumerWidget {
  const DesktopAppShareSheet({super.key, required this.contribution});

  final DesktopAppContribution contribution;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final desktop = t.pages.settings.routing.appBasedRouting.desktop;
    final share = t.pages.settings.routing.appBasedRouting.share;
    final c = contribution;
    final ticked = useState(<String>{});
    final opened = useState(<String>{});
    final where = useState<ShareDestination?>(null);
    // the bot was started from this sheet: step 1 is done
    final started = useState(false);

    void toggle(Set<String> ids) => ticked.value = ids.every(ticked.value.contains)
        ? ({...ticked.value}..removeAll(ids))
        : {...ticked.value, ...ids};

    /// What is sent about an app: its programs, or for an edited app what was added (+) and removed (−).
    String detail(DesktopAppEntry a, {required bool edited}) => [
      for (final p in a.programs)
        if (!edited)
          DesktopAppCatalog.fileName(p.program.value)
        else if (p.added && p.ticked)
          '+ ${DesktopAppCatalog.fileName(p.program.value)}'
        else if (!p.added && !p.ticked)
          '− ${DesktopAppCatalog.fileName(p.program.value)}',
    ].join(', ');

    Widget group(String key, String title, String note, List<DesktopAppEntry> apps, {bool edited = false}) =>
        ShareGroup(
          title: title,
          note: note,
          chosen: apps.where((a) => ticked.value.contains(a.id)).length,
          open: opened.value.contains(key),
          onOpen: () =>
              opened.value = opened.value.contains(key) ? ({...opened.value}..remove(key)) : {...opened.value, key},
          onTickAll: () => toggle({for (final a in apps) a.id}),
          rows: [
            for (final a in apps)
              ShareAppRow(
                leading: DesktopAppAvatar(a, size: 36, badges: false),
                name: a.name,
                detail: detail(a, edited: edited),
                ticked: ticked.value.contains(a.id),
                onTick: () => toggle({a.id}),
              ),
          ],
        );

    final mine = [
      for (final a in c.newApps)
        if (a.origin == DesktopAppOrigin.custom) a,
    ];
    final installed = [
      for (final a in c.newApps)
        if (a.origin == DesktopAppOrigin.installed) a,
    ];
    final chosen = ticked.value;
    final n = chosen.length;

    Future<bool> openBot() =>
        openAppsBot(info: ref.read(appInfoProvider.future), language: ref.read(localePreferencesProvider).languageCode);

    Future<void> toGithub() async {
      final toast = ref.read(inAppNotificationControllerProvider);
      Navigator.of(context).pop();
      if (c.fitsUrl(chosen)) {
        await UriUtils.tryLaunch(c.issueUrl(chosen));
        return;
      }
      // too long for a link: the list goes through the clipboard, and the issue asks to paste it
      await Clipboard.setData(ClipboardData(text: c.issueBody(chosen)));
      toast.showInfoToast(desktop.shareCopied);
      await UriUtils.tryLaunch(c.issueUrl(chosen, pasteBody: true));
    }

    // a computer: the list goes through the clipboard into the bot's chat
    Future<void> copyToBot() async {
      final toast = ref.read(inAppNotificationControllerProvider);
      final bot = openBot();
      Navigator.of(context).pop();
      await Clipboard.setData(ClipboardData(text: c.issueBody(chosen)));
      toast.showInfoToast(share.bot.copied);
      await bot;
    }

    // iOS: a file through the share sheet, as on Android
    Future<void> fileToBot() async {
      final file = File(p.join(ref.read(appDirectoriesProvider).requireValue.tempDir.path, c.fileName));
      await file.writeAsString(c.encode(chosen), flush: true);
      await UriUtils.tryShareFile(file.uri, mimeType: 'application/json', text: '#apps ${c.platform.name}');
    }

    return ShareSheetFrame(
      title: share.title,
      intro: share.intro,
      sendTo: share.sendTo,
      groups: [
        if (mine.isNotEmpty) group('mine', desktop.madeByYou, desktop.shareMineNote, mine),
        if (installed.isNotEmpty) group('installed', desktop.shareInstalled, desktop.shareInstalledNote, installed),
        if (c.edited.isNotEmpty) group('edited', desktop.shareEditedApps, desktop.fromList, c.edited, edited: true),
      ],
      destinations: ShareDestinations(
        chosen: where.value,
        onChoose: (d) => where.value = d,
        github: (share.github.title, share.github.note, share.github.account),
        telegram: (share.bot.title, share.bot.note, share.bot.account),
        githubAction: ShareAction(
          label: share.github.send(n: n),
          onPressed: n == 0 ? null : toGithub,
        ),
        telegramAction: c.platform == DesktopPlatform.ios
            ? ShareBotSteps(
                open: share.bot.start,
                send: share.bot.send(n: n),
                onOpen: () {
                  started.value = true;
                  openBot();
                },
                opened: started.value,
                onSend: n == 0 ? null : fileToBot,
              )
            : ShareAction(
                label: share.bot.copy(n: n),
                onPressed: n == 0 ? null : copyToBot,
              ),
      ),
    );
  }
}
