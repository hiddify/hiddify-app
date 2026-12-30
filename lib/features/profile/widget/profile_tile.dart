import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/model/trusted_links.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/widget/adaptive_icon.dart';
import 'package:hiddify/core/widget/adaptive_menu.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hiddify/features/profile/protection/unlock_profile.dart';
import 'package:hiddify/features/profile/tools/profile_tools_widgets.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/widget/server_upgrade.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// How a [ProfileTile] looks while it is dragged in a reorderable list: only the card itself. The
/// list's default puts the whole item on a square, raised surface, which shows behind the round
/// corners of the card and in the gap below it.
Widget profileDragDecorator(Widget child, int index, Animation<double> animation) =>
    Material(type: MaterialType.transparency, child: child);

class ProfileTile extends HookConsumerWidget {
  const ProfileTile({
    super.key,
    required this.profile,
    this.isMain = false,
    this.margin = EdgeInsets.zero,
    this.dragIndex,
    this.selectionMode = false,
    this.selected = false,
    this.onToggleSelection,
    this.onLongPress,
  });

  final ProfileEntity profile;

  /// home screen active profile card
  final bool isMain;
  final EdgeInsets margin;

  /// Where this profile stands in the list, when the list can be reordered. The handle at the
  /// end of the tile then moves it; without this the tile has no handle.
  final int? dragIndex;

  /// Multi-selection (the profiles page's power tools): the tile shows a
  /// checkbox, a tap toggles instead of activating, and the action menu and
  /// drag handle stand down until selection ends.
  final bool selectionMode;
  final bool selected;
  final VoidCallback? onToggleSelection;

  /// Long-press outside selection mode enters it with this profile picked.
  final VoidCallback? onLongPress;

  /// Whether this profile can be moved: not the active one, and not a pinned one, which both
  /// always stand first.
  bool get _canDrag => dragIndex != null && !selectionMode && !profile.active && !profile.pinned;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);

    final selectActiveMutation = useMutation(
      initialOnFailure: (err) {
        ref.read(inAppNotificationControllerProvider).showErrorToast(t.presentShortError(err));
      },
      initialOnSuccess: () {
        if (context.mounted && context.canPop()) context.pop();
      },
    );

    final subInfo = switch (profile) {
      RemoteProfileEntity(:final subInfo) => subInfo,
      _ => null,
    };

    final showActionButton = profile is RemoteProfileEntity || !isMain;

    void handleTap() {
      if (selectionMode) {
        onToggleSelection?.call();
        return;
      }
      if (isMain) {
        if (Breakpoint(context).isMobile()) {
          ref.read(bottomSheetsNotifierProvider.notifier).showProfilesOverview();
        } else {
          context.goNamed('profiles');
        }
        return;
      }
      if (selectActiveMutation.state.isInProgress) return;
      selectActiveMutation.setFuture(ref.read(profilesNotifierProvider.notifier).selectActiveProfile(profile.id));
      if (context.canPop()) {
        context.pop();
      } else {
        context.goNamed('home');
      }
    }

    // Provider links (profile-web-page-url / support-url) show as separate pills
    // below the main card, for remote profiles.
    final RemoteProfileEntity? remote = profile is RemoteProfileEntity ? profile as RemoteProfileEntity : null;
    final bool showLinks =
        ProfileTileConst.showProviderLinks &&
        isMain &&
        remote != null &&
        ((remote.webPageUrl?.isNotEmpty ?? false) || (remote.supportUrl?.isNotEmpty ?? false));

    final card = Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        side: selected
            ? BorderSide(color: theme.colorScheme.primary, width: 2)
            : profile.active
            ? BorderSide(color: theme.colorScheme.outline)
            : BorderSide.none,
        borderRadius: showLinks ? ProfileTileConst.topOnlyBorderRadius : ProfileTileConst.cardBorderRadius,
      ),
      elevation: profile.active ? 0 : 1,
      child: IntrinsicHeight(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (selectionMode) ...[
                SizedBox(
                  width: 48,
                  child: Semantics(
                    checked: selected,
                    label: profile.name,
                    child: Checkbox(value: selected, onChanged: (_) => onToggleSelection?.call()),
                  ),
                ),
                const Gap(1),
              ] else if (showActionButton) ...[
                SizedBox(
                  width: 48,
                  child: Semantics(
                    sortKey: const OrdinalSortKey(1),
                    child: ProfileActionButton(profile, !isMain, squareBottom: showLinks),
                  ),
                ),
                if (profile.active) VerticalDivider(width: 1, color: theme.colorScheme.outline) else const Gap(1),
              ],
              Expanded(child: _body(context, t, theme, subInfo, showActionButton, handleTap, showLinks)),
              if (_canDrag)
                SizedBox(
                  width: 48,
                  child: Tooltip(
                    message: t.pages.profiles.reorder,
                    child: ReorderableDragStartListener(
                      index: dragIndex!,
                      // the whole strip takes the drag, not only the icon
                      child: const ColoredBox(
                        color: Colors.transparent,
                        child: Center(child: Icon(Icons.drag_handle_rounded)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: margin,
      child: showLinks
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                card,
                ProfileLinkButtons(webPageUrl: remote.webPageUrl, supportUrl: remote.supportUrl),
              ],
            )
          : card,
    );
  }

  /// The tappable content: the profile name (wrapped with a dropdown
  /// affordance on the main card) followed by the subscription info.
  Widget _body(
    BuildContext context,
    TranslationsEn t,
    ThemeData theme,
    SubscriptionInfo? subInfo,
    bool showActionButton,
    VoidCallback onTap,
    bool squareBottom,
  ) {
    return Semantics(
      button: true,
      sortKey: isMain ? const OrdinalSortKey(0) : null,
      focused: isMain,
      liveRegion: isMain,
      namesRoute: isMain,
      label: isMain ? t.pages.profiles.viewAllProfiles : null,
      child: InkWell(
        // with the drag handle after it, the body touches no corner of the card
        borderRadius: _canDrag
            ? BorderRadius.zero
            : showActionButton
            ? ProfileTileConst.endBorderRadius(Directionality.of(context), squareBottom: squareBottom)
            : (squareBottom ? ProfileTileConst.topOnlyBorderRadius : ProfileTileConst.cardBorderRadius),
        onTap: onTap,
        onLongPress: selectionMode ? null : onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _title(t, theme),
              if (subInfo != null) ...[
                const Gap(4),
                RemainingTrafficIndicator(subInfo.ratio),
                const Gap(4),
                ProfileSubscriptionInfo(subInfo),
                const Gap(4),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Profile name with a trailing affordance: a dropdown on the main card, or a
  /// pin badge on list rows when the profile is pinned.
  Widget _title(TranslationsEn t, ThemeData theme) {
    final nameText = Text(
      profile.name,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: theme.textTheme.titleMedium,
      semanticsLabel: isMain || profile.active
          ? t.pages.profiles.activeProfileName(name: profile.name)
          : t.pages.profiles.nonActiveProfileName(name: profile.name),
    );

    final Widget? trailing = isMain
        ? const Icon(Icons.arrow_drop_down_rounded)
        : profile.pinned
        ? Icon(Icons.push_pin, size: 16, color: theme.colorScheme.onSurfaceVariant)
        : null;

    // a server the active profile uses needs an upgrade before a compatibility path it takes is
    // removed; nothing shows otherwise
    final Widget? upgrade = profile.active ? const ProfileServerUpgradeIcon() : null;
    // a small mark when every proxy of the profile is serverless
    final Widget? serverless = profile.isServerless ? ServerlessMark(t: t) : null;
    // when a subscription last updated, short, so one that keeps failing stands out in the list;
    // not on the home card
    final Widget? updated = switch (profile) {
      RemoteProfileEntity(:final lastUpdate) when !isMain => ProfileUpdatedAgo(lastUpdate, t: t),
      _ => null,
    };
    if (isMain && trailing == null && upgrade == null && serverless == null && updated == null) return nameText;

    final row = Row(
      children: [
        Expanded(child: nameText),
        if (updated != null) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: updated),
        if (!isMain)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: ProfileHealthBadge(profile: profile),
          ),
        if (serverless != null) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: serverless),
        ?upgrade,
        if (trailing != null) Padding(padding: const EdgeInsetsDirectional.only(start: 8), child: trailing),
      ],
    );
    if (!isMain) return row;

    // On the main card the title is wrapped so it reads as a single affordance.
    return Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: row);
  }
}

class ProfileActionButton extends HookConsumerWidget {
  const ProfileActionButton(this.profile, this.showAllActions, {super.key, this.squareBottom = false});

  final ProfileEntity profile;
  final bool showAllActions;

  /// Zeroes this button's bottom corner, matching the card when a link chip
  /// is attached flush below it.
  final bool squareBottom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final update = ref.watch(updateProfileNotifierProvider(profile.id));
    final isUpdating = update.isLoading;
    // Success/failure flash is derived straight from the provider state, which
    // UpdateProfileNotifier holds for 2s then resets. It lives in the provider
    // (not widget state), so it survives the list re-sorting after an update.
    final bool? outcome = isUpdating
        ? null
        : update.hasError
        ? false
        : (update.value != null ? true : null);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      // drive(), not CurvedAnimation: the switcher calls this builder again on every rebuild,
      // and a CurvedAnimation registers itself on the switcher's controller and is never
      // disposed, so every rebuild of the tile leaked two of them for good.
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation.drive(CurveTween(curve: const Interval(0, 0.6, curve: Curves.easeOut))),
        child: ScaleTransition(
          scale: animation.drive(CurveTween(curve: Curves.easeOutBack)),
          child: child,
        ),
      ),
      // Expand children so the interactive leading keeps its full tap target.
      layoutBuilder: (currentChild, previousChildren) => Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [...previousChildren, if (currentChild != null) currentChild],
      ),
      child: _leading(context, ref, t, isUpdating, outcome),
    );
  }

  /// The current leading content. Each state carries a distinct key so the
  /// [AnimatedSwitcher] cross-fades between them.
  Widget _leading(BuildContext context, WidgetRef ref, TranslationsEn t, bool isUpdating, bool? outcome) {
    if (profile case RemoteProfileEntity()) {
      // While updating, the leading is a spinning indicator; its action is blocked.
      if (isUpdating) {
        return Semantics(
          key: const ValueKey('updating'),
          label: t.pages.profiles.update,
          liveRegion: true,
          child: Tooltip(message: t.pages.profiles.update, child: const _UpdatingIndicator()),
        );
      }

      // Transient success/failure feedback shown for 2s right after the spinner.
      if (outcome case final success?) {
        return Semantics(
          key: ValueKey(success),
          label: success ? t.pages.profiles.msg.update.success : t.pages.profiles.msg.update.failure,
          liveRegion: true,
          child: Icon(
            success ? Icons.check_circle_outline_rounded : Icons.error_outline_rounded,
            color: success ? Colors.green : Theme.of(context).colorScheme.error,
          ),
        );
      }

      if (!showAllActions) {
        return Semantics(
          key: const ValueKey('update'),
          button: true,
          child: Tooltip(
            message: t.pages.profiles.update,
            child: InkWell(
              borderRadius: ProfileTileConst.startBorderRadius(Directionality.of(context), squareBottom: squareBottom),
              onTap: () => ref
                  .read(updateProfileNotifierProvider(profile.id).notifier)
                  .updateProfile(profile as RemoteProfileEntity),
              child: const Icon(Icons.sync_rounded),
            ),
          ),
        );
      }
    }
    return ProfileActionsMenu(profile, (context, toggleVisibility, _) {
      return Semantics(
        button: true,
        child: Tooltip(
          message: MaterialLocalizations.of(context).showMenuTooltip,
          child: InkWell(
            borderRadius: ProfileTileConst.startBorderRadius(Directionality.of(context), squareBottom: squareBottom),
            onTap: toggleVisibility,
            child: Icon(AdaptiveIcon(context).more),
          ),
        ),
      );
    }, key: const ValueKey('menu'));
  }
}

/// A minimal, continuously spinning icon shown in the leading slot while a
/// remote profile is being updated.
class _UpdatingIndicator extends StatefulWidget {
  const _UpdatingIndicator();

  @override
  State<_UpdatingIndicator> createState() => _UpdatingIndicatorState();
}

class _UpdatingIndicatorState extends State<_UpdatingIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))
    ..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // the spin repaints the icon alone, not the tile
    return RepaintBoundary(
      child: RotationTransition(
        turns: ReverseAnimation(_controller),
        child: Icon(Icons.sync_rounded, color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}

class ProfileActionsMenu extends HookConsumerWidget {
  const ProfileActionsMenu(this.profile, this.builder, {super.key, this.child});

  final ProfileEntity profile;
  final AdaptiveMenuBuilder builder;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    // null while it loads, which it does again after every change of the profile (an update): what
    // a protected profile must not offer is left out until then, and Share asks for it when tapped
    final lock = ref.watch(profileLockProvider(profile)).value;

    // the tile is in the profiles sheet or on a page; the sheet stays open when the window changes its
    // width, so the layout does not tell which
    void closeSheet() {
      if (ModalRoute.of(context) is PopupRoute) context.pop();
    }

    final menuItems = [
      AdaptiveMenuItem(
        title: profile.pinned ? t.common.unpin : t.common.pin,
        leadingIcon: Icon(profile.pinned ? Icons.push_pin : Icons.push_pin_outlined),
        onTap: () => ref.read(profilesNotifierProvider.notifier).togglePin(profile),
      ),
      if (profile case RemoteProfileEntity())
        AdaptiveMenuItem(
          title: t.common.update,
          leadingIcon: const Icon(Icons.sync_rounded),
          onTap: () {
            if (ref.read(updateProfileNotifierProvider(profile.id)).isLoading) {
              return;
            }
            ref.read(updateProfileNotifierProvider(profile.id).notifier).updateProfile(profile as RemoteProfileEntity);
          },
        ),
      AdaptiveMenuItem(
        title: t.common.share,
        leadingIcon: Icon(AdaptiveIcon(context).share),
        onTap: () async {
          final dialogs = ref.read(dialogNotifierProvider.notifier);
          final ProfileLock current = lock ?? await ref.read(profileLockProvider(profile).future);
          if (current.isProtected) {
            // an encrypted profile is shared only as the encrypted text it came as
            final encrypted = switch (profile) {
              RemoteProfileEntity(:final url) => url,
              _ => await ref.read(profilesNotifierProvider.notifier).rawConfig(profile),
            };
            await dialogs.showShareProfile(name: profile.name, loadConfig: () async => '', encryptedText: encrypted);
            return;
          }
          final link = switch (profile) {
            RemoteProfileEntity(:final url, :final name) => LinkParser.generateSubShareLink(url, name),
            _ => '',
          };
          await dialogs.showShareProfile(
            name: profile.name,
            link: link.isEmpty ? null : link,
            loadConfig: () => ref.read(profilesNotifierProvider.notifier).generateConfig(profile),
          );
        },
      ),
      if (lock?.canEdit ?? false)
        AdaptiveMenuItem(
          leadingIcon: const Icon(Icons.edit_rounded),
          title: t.common.edit,
          onTap: () {
            closeSheet();
            context.goNamed('profileDetails', pathParameters: {'id': profile.id});
          },
        ),
      // which of its proxies run, without opening or choosing the profile
      AdaptiveMenuItem(
        leadingIcon: const Icon(Icons.filter_alt_outlined),
        title: t.pages.proxies.filter.title,
        onTap: () {
          final keepTop = ref.read(keepTopNotifierProvider.notifier);
          closeSheet();
          keepTop.choose(profile);
        },
      ),
      if (lock != null && lock.content != ProfileProtection.none)
        AdaptiveMenuItem(
          leadingIcon: const Icon(Icons.lock_open_rounded),
          title: t.pages.profiles.protection.unlock,
          onTap: () => unlockProfile(ref, profile),
        ),
      AdaptiveMenuItem(
        leadingIcon: const Icon(Icons.delete_outline_rounded),
        title: t.common.delete,
        onTap: () async => await ref
            .read(dialogNotifierProvider.notifier)
            .showConfirmation(
              title: t.dialogs.confirmation.profile.delete.title,
              message: t.dialogs.confirmation.profile.delete.msg,
            )
            .then((deleteConfirmed) async {
              if (!deleteConfirmed) return;
              await ref.read(profilesNotifierProvider.notifier).deleteProfile(profile);
            }),
      ),
    ];

    return AdaptiveMenu(builder: builder, items: menuItems, child: child);
  }
}

/// Provider links from the `profile-web-page-url` / `support-url` subscription
/// headers, rendered as a single full-width pill below the main card.
///
/// One link fills the row as a static chip. Two links share the slot and
/// swap every few seconds: the current chip slides fully up and out, then
/// the next slides down from the top into place.
class ProfileLinkButtons extends HookConsumerWidget {
  const ProfileLinkButtons({super.key, this.webPageUrl, this.supportUrl});

  final String? webPageUrl;
  final String? supportUrl;

  /// Top-line label:
  /// - Telegram (`t.me` / `telegram.me`): the path after the host, which covers
  ///   every form — `hiddify`, `c/2681822178/1`, `joinchat/xxx`, `+xxx`.
  /// - GitHub: the provider (repo owner) — e.g. `barry-far`.
  /// - anything else: the domain.
  static String _value(String url) {
    final uri = Uri.parse(url);
    final host = uri.host.startsWith("www.") ? uri.host.substring(4) : uri.host;
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();

    if (const ["t.me", "telegram.me"].contains(host)) {
      return segments.isEmpty ? host : segments.join("/");
    }
    if (host == "github.com" && segments.isNotEmpty) {
      return segments.first;
    }
    return host;
  }

  /// Brand icon for the link's platform (leading), or null for a generic site.
  /// The logo SVG of a known support host, null for any other.
  static String? _leadingIcon(String url) {
    final host = Uri.parse(url).host;
    final bare = host.startsWith("www.") ? host.substring(4) : host;
    if (const ["t.me", "telegram.me"].contains(bare)) return "assets/images/orgs/telegram.svg";
    if (bare == "github.com") return "assets/images/orgs/github.svg";
    return null;
  }

  /// Confirm before opening a subscription-provided link. Curated/trusted links
  /// (see [TrustedLinks]) get a light confirmation; anything else gets a serious
  /// anti-impersonation warning with a countdown, so scammers can't pass off a
  /// look-alike channel/site as an official one.
  static Future<void> _confirmAndOpen(WidgetRef ref, TranslationsEn t, String url) async {
    final notifier = ref.read(dialogNotifierProvider.notifier);
    final bool confirmed;
    if (TrustedLinks.isTrusted(url)) {
      confirmed = await notifier.showConfirmation(
        title: t.components.subscriptionInfo.openLinkTitle,
        message: url,
        positiveBtnTxt: t.components.subscriptionInfo.openLinkAction,
      );
    } else {
      confirmed = await notifier.showUnknownDomainsWarning(url: url);
    }
    if (confirmed) await UriUtils.tryLaunch(Uri.parse(url));
  }

  static const _chipRadius = BorderRadius.only(bottomLeft: Radius.circular(12), bottomRight: Radius.circular(12));

  static Widget _chip(ThemeData theme, VoidCallback onTap, String url, String title) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: theme.colorScheme.surfaceContainer,
      borderRadius: _chipRadius,
      border: Border(
        left: BorderSide(color: theme.colorScheme.outline),
        right: BorderSide(color: theme.colorScheme.outline),
        bottom: BorderSide(color: theme.colorScheme.outline),
      ),
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: _chipRadius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              if (_leadingIcon(url) case final icon?) ...[
                SvgPicture.asset(
                  icon,
                  width: 24,
                  height: 24,
                  colorFilter: ColorFilter.mode(theme.colorScheme.onSurfaceVariant, BlendMode.srcIn),
                ),
                const Gap(8),
              ],
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    // const Gap(1),
                    Text(
                      _value(url),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurface),
                    ),
                  ],
                ),
              ),
              const Gap(4),
              Icon(Icons.open_in_new_rounded, size: 16, color: theme.colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    final items = [
      if (webPageUrl case final url? when url.isNotEmpty) (url, t.components.subscriptionInfo.openWebPage),
      if (supportUrl case final url? when url.isNotEmpty) (url, t.components.subscriptionInfo.support),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    if (items.length == 1) {
      final (url, title) = items.single;
      return SizedBox(
        width: double.infinity,
        child: _chip(Theme.of(context), () => _confirmAndOpen(ref, t, url), url, title),
      );
    }
    return _LinkChipCarousel(items: items);
  }
}

/// Cycles [items] one at a time: holds for [holdDuration], slides fully out
/// upward over [slideDuration], swaps content while hidden, then slides the
/// next item down from the top into place.
class _LinkChipCarousel extends HookConsumerWidget {
  const _LinkChipCarousel({required this.items});

  final List<(String url, String title)> items;

  static const _holdDuration = Duration(seconds: 10);
  static const _slideDuration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final index = useState(0);
    final offset = useState(Offset.zero);
    // Paused while the confirmation dialog is open, so the chip doesn't swap
    // out from under the URL the user is reviewing.
    final paused = useState(false);

    useEffect(() {
      var active = true;
      Future<void> loop() async {
        while (active) {
          await Future.delayed(_holdDuration);
          while (active && paused.value) {
            await Future.delayed(const Duration(milliseconds: 200));
          }
          if (!active) return;
          offset.value = const Offset(0, -1);
          await Future.delayed(_slideDuration);
          if (!active) return;
          index.value = (index.value + 1) % items.length;
          offset.value = Offset.zero;
        }
      }

      loop();
      return () => active = false;
    }, [items.length]);

    final (url, title) = items[index.value];
    return SizedBox(
      width: double.infinity,
      child: ClipRect(
        child: AnimatedSlide(
          offset: offset.value,
          duration: _slideDuration,
          curve: Curves.easeInOut,
          child: ProfileLinkButtons._chip(
            theme,
            () async {
              paused.value = true;
              await ProfileLinkButtons._confirmAndOpen(ref, t, url);
              if (context.mounted) paused.value = false;
            },
            url,
            title,
          ),
        ),
      ),
    );
  }
}

class ProfileSubscriptionInfo extends HookConsumerWidget {
  const ProfileSubscriptionInfo(this.subInfo, {super.key});

  final SubscriptionInfo subInfo;

  (String, Color?) remainingText(TranslationsEn t, ThemeData theme) {
    if (subInfo.isExpired) {
      return (t.components.subscriptionInfo.expired, theme.colorScheme.error);
    } else if (subInfo.ratio >= 1) {
      return (t.components.subscriptionInfo.noTraffic, theme.colorScheme.error);
    } else if (subInfo.remaining.inDays > 365) {
      return (t.components.subscriptionInfo.remainingUnlimited, null);
    } else {
      return (t.components.subscriptionInfo.remainingDuration(days: subInfo.remaining.inDays), null);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);

    final remaining = remainingText(t, theme);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Directionality(
          textDirection: TextDirection.ltr,
          child: Flexible(
            child: Text(
              subInfo.total >
                      10 *
                          1099511627776 //10TB
                  ? "∞ GB"
                  : subInfo.consumption.sizeOf(subInfo.total),
              semanticsLabel: t.components.subscriptionInfo.remainingTrafficSemanticLabel(
                consumed: subInfo.consumption.sizeGB(),
                total: subInfo.total.sizeGB(),
              ),
              style: theme.textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        Flexible(
          child: Text(
            remaining.$1,
            style: theme.textTheme.bodySmall?.copyWith(color: remaining.$2),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// TODO change colors
class RemainingTrafficIndicator extends StatelessWidget {
  const RemainingTrafficIndicator(this.ratio, {super.key});

  final double ratio;

  @override
  Widget build(BuildContext context) {
    return LinearProgressIndicator(value: ratio, borderRadius: BorderRadius.circular(16), minHeight: 6);
  }
}

/// How long ago a profile last updated at [now], in the largest whole unit: "just now" under a
/// minute (and for a time ahead of [now], from a clock that moved back), then minutes, hours, days.
String profileUpdatedAgo(TranslationsEn t, DateTime lastUpdate, DateTime now) {
  final ago = now.difference(lastUpdate);
  final info = t.components.subscriptionInfo;
  if (ago.inMinutes < 1) return info.updatedJustNow;
  if (ago.inHours < 1) return info.updatedMinutesAgo(n: ago.inMinutes);
  if (ago.inDays < 1) return info.updatedHoursAgo(n: ago.inHours);
  return info.updatedDaysAgo(n: ago.inDays);
}

/// [profileUpdatedAgo] in a few letters, for beside the profile's name: "now", then "2m", "3h", "5d".
String profileUpdatedAgoShort(TranslationsEn t, DateTime lastUpdate, DateTime now) {
  final ago = now.difference(lastUpdate);
  final short = t.components.subscriptionInfo.updatedShort;
  if (ago.inMinutes < 1) return short.now;
  if (ago.inHours < 1) return short.minutes(n: ago.inMinutes);
  if (ago.inDays < 1) return short.hours(n: ago.inHours);
  return short.days(n: ago.inDays);
}

/// When a subscription last updated, as a small icon and [profileUpdatedAgoShort]; a long press or
/// hover, and a screen reader, give the whole sentence.
class ProfileUpdatedAgo extends StatelessWidget {
  const ProfileUpdatedAgo(this.lastUpdate, {super.key, required this.t});

  final DateTime lastUpdate;
  final TranslationsEn t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final now = DateTime.now();
    final long = profileUpdatedAgo(t, lastUpdate, now);
    return Tooltip(
      message: long,
      child: Semantics(
        label: long,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.update_rounded, size: 14, color: color),
            const Gap(2),
            Text(profileUpdatedAgoShort(t, lastUpdate, now), style: theme.textTheme.labelSmall?.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}

/// The small mark of a profile whose proxies are all serverless: they connect straight to the sites, with no
/// server between. A long press or hover says what it means.
class ServerlessMark extends StatelessWidget {
  const ServerlessMark({super.key, required this.t});

  final TranslationsEn t;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.tertiary;
    return Tooltip(
      message: t.pages.profiles.serverlessHint,
      child: Semantics(
        label: t.pages.profiles.serverlessHint,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: 0.6)),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt_rounded, size: 12, color: color),
              const Gap(2),
              Text(t.pages.profiles.serverless, style: theme.textTheme.labelSmall?.copyWith(color: color)),
            ],
          ),
        ),
      ),
    );
  }
}
