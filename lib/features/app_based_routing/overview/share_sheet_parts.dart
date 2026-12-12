import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:material_ui/material_ui.dart';

/// The parts every platform's App-based routing share sheet is built from, so Android, iOS and desktop look and
/// work alike: a group header, an app row, and where it goes (GitHub or the Telegram bot) with its send button.

/// A group of apps: always shown with what it holds and how many are ticked; a tap opens or closes it.
class ShareGroupHeader extends StatelessWidget {
  const ShareGroupHeader({
    super.key,
    required this.title,
    required this.note,
    required this.chosen,
    required this.total,
    required this.open,
    required this.onOpen,
    required this.onTickAll,
  });

  final String title;
  final String note;
  final int chosen;
  final int total;
  final bool open;
  final VoidCallback onOpen;
  final VoidCallback onTickAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 12, 10),
        child: Row(
          children: [
            AnimatedRotation(
              turns: open ? .25 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.chevron_right_rounded, color: scheme.primary),
            ),
            const Gap(8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary)),
                      ),
                      const Gap(8),
                      // filled once some apps are ticked
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
                        decoration: BoxDecoration(
                          color: chosen > 0 ? scheme.primary : scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$chosen/$total',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: chosen > 0 ? scheme.onPrimary : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(note, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            // the whole group: ticked, partly (some apps), or not
            Checkbox(
              tristate: true,
              value: chosen == total
                  ? true
                  : chosen == 0
                  ? false
                  : null,
              onChanged: (_) => onTickAll(),
            ),
          ],
        ),
      ),
    );
  }
}

/// One app in a group: its picture, name, what is sent about it, and its tick.
class ShareAppRow extends StatelessWidget {
  const ShareAppRow({
    super.key,
    required this.leading,
    required this.name,
    required this.detail,
    required this.ticked,
    required this.onTick,
    this.detailColor,
  });

  final Widget leading;
  final String name;
  final String detail;
  final bool ticked;
  final VoidCallback onTick;
  final Color? detailColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsetsDirectional.only(start: 48, end: 12),
      leading: SizedBox.square(dimension: 36, child: leading),
      title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        detail,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(color: detailColor ?? theme.colorScheme.onSurfaceVariant),
      ),
      trailing: Checkbox(value: ticked, onChanged: (_) => onTick()),
      onTap: onTick,
    );
  }
}

enum ShareDestination { github, telegram }

/// Where the ticked apps go: both places, one above the other, each saying what it means, so the user picks
/// knowingly. Nothing is picked at first; the picked place opens to show its own action, so what it does is plainly
/// part of that place.
class ShareDestinations extends StatelessWidget {
  const ShareDestinations({
    super.key,
    required this.chosen,
    required this.onChoose,
    required this.github,
    required this.telegram,
    required this.githubAction,
    required this.telegramAction,
  });

  final ShareDestination? chosen;
  final ValueChanged<ShareDestination> onChoose;

  /// Each place's title and what it means for the user.
  final (String, String) github;
  final (String, String) telegram;

  /// What each place does, shown inside it once it is picked.
  final Widget githubAction;
  final Widget telegramAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget card(ShareDestination d, String logo, (Color, Color) colors, (String, String) text, Widget action) =>
        _DestinationCard(
          logo: logo,
          color: colors.$1,
          fill: colors.$2,
          text: text,
          on: chosen == d,
          onTap: () => onChoose(d),
          action: action,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // GitHub's mark is black with a white cat, swapped on dark; Telegram's is blue with a white plane
        card(
          ShareDestination.github,
          Assets.images.orgs.github.path,
          (scheme.onSurface, scheme.surface),
          github,
          githubAction,
        ),
        const Gap(8),
        card(
          ShareDestination.telegram,
          Assets.images.orgs.telegram.path,
          (const Color(0xFF26A5E4), Colors.white),
          telegram,
          telegramAction,
        ),
      ],
    );
  }
}

/// Sending to the Telegram bot takes two steps toward one goal, shown as two equal, numbered buttons one above the
/// other: open the bot (Telegram only lists chats the user already has; needed the first time only), then send the
/// file to it. Each label says it all, with no note under it.
class ShareBotSteps extends StatelessWidget {
  const ShareBotSteps({
    super.key,
    required this.open,
    required this.send,
    required this.onOpen,
    required this.onSend,
    this.opened = false,
  });

  final String open;
  final String send;
  final VoidCallback onOpen;
  final VoidCallback? onSend;

  /// The bot was opened in this sheet: step 1 shows a tick.
  final bool opened;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    Widget step(int n, String label, VoidCallback? onPressed, {bool done = false}) => SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 0)),
        // the number at the start, the label centered in the rest
        child: Row(
          children: [
            // the step's number in a thin ring, in the label's color, so it reads as an order and not a count
            Builder(
              builder: (context) {
                final fg = onPressed == null ? scheme.onSurface.withValues(alpha: .38) : scheme.onPrimary;
                return Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: fg.withValues(alpha: .7), width: 1.5),
                  ),
                  child: done
                      ? Icon(Icons.check_rounded, size: 14, color: fg)
                      : Text(
                          '$n',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w600,
                            height: 1,
                          ),
                        ),
                );
              },
            ),
            Expanded(
              child: Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 20),
          ],
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        step(1, open, onOpen, done: opened),
        const Gap(8),
        step(2, send, onSend),
      ],
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.logo,
    required this.color,
    required this.fill,
    required this.text,
    required this.on,
    required this.onTap,
    required this.action,
  });

  final Widget action;

  /// The place's own logo (a Simple Icons SVG).
  final String logo;

  /// The logo's own brand color.
  final Color color;

  /// The color inside the logo's cut-outs.
  final Color fill;
  final (String, String) text;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = on ? scheme.onSecondaryContainer : scheme.onSurface;
    return Material(
      color: on ? scheme.secondaryContainer : scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      // the logo's cut-outs (the plane, the cat) filled as in the real logo, not with the card
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
                          ),
                          SvgPicture.asset(
                            logo,
                            width: 20,
                            height: 20,
                            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                          ),
                        ],
                      ),
                      const Gap(8),
                      Expanded(
                        child: Text(text.$1, style: theme.textTheme.titleSmall?.copyWith(color: fg)),
                      ),
                      Icon(
                        on ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                        size: 20,
                        color: on ? scheme.primary : scheme.outline,
                      ),
                    ],
                  ),
                  const Gap(4),
                  Text(text.$2, style: theme.textTheme.bodySmall?.copyWith(color: on ? fg : scheme.onSurfaceVariant)),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: on
                ? Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: action)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// A group: its header, its apps while it is open, and a line under it.
class ShareGroup extends StatelessWidget {
  const ShareGroup({
    super.key,
    required this.title,
    required this.note,
    required this.chosen,
    required this.open,
    required this.onOpen,
    required this.onTickAll,
    required this.rows,
  });

  final String title;
  final String note;
  final int chosen;
  final bool open;
  final VoidCallback onOpen;
  final VoidCallback onTickAll;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ShareGroupHeader(
        title: title,
        note: note,
        chosen: chosen,
        total: rows.length,
        open: open,
        onOpen: onOpen,
        onTickAll: onTickAll,
      ),
      if (open) ...rows,
      const Divider(height: 1, indent: 16, endIndent: 16),
    ],
  );
}

/// The share sheet itself, the same on every platform: the title and what it is for, the groups, then where it
/// goes. It scrolls as a whole once it is taller than the screen allows.
class ShareSheetFrame extends StatelessWidget {
  const ShareSheetFrame({
    super.key,
    required this.title,
    required this.intro,
    required this.sendTo,
    required this.groups,
    required this.destinations,
  });

  final String title;
  final String intro;
  final String sendTo;
  final List<Widget> groups;
  final Widget destinations;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screen = MediaQuery.sizeOf(context).height;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: math.min(760.0, screen * .9)),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
              child: Text(
                intro,
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            ...groups,
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(sendTo, style: theme.textTheme.titleSmall),
            ),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: destinations),
          ],
        ),
      ),
    );
  }
}
