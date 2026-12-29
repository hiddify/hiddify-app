import 'package:dartx/dartx.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/app_info/app_info_provider.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/home/widget/connection_button.dart';
import 'package:hiddify/features/home/widget/forwarding_card.dart';
import 'package:hiddify/features/home/widget/local_proxy_hint.dart';
import 'package:hiddify/features/home/widget/switch_profile_hint.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/widget/profile_tile.dart';
import 'package:hiddify/features/proxy/active/active_proxy_card.dart';
import 'package:hiddify/features/proxy/active/active_proxy_delay_indicator.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sliver_tools/sliver_tools.dart';

class HomePage extends HookConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final t = ref.watch(translationsProvider).requireValue;
    // final hasAnyProfile = ref.watch(hasAnyProfileProvider);
    final activeProfile = ref.watch(activeProfileProvider);

    return Scaffold(
      appBar: AppBar(
        // leading: (RootScaffold.stateKey.currentState?.hasDrawer ?? false) && showDrawerButton(context)
        //     ? DrawerButton(
        //         onPressed: () {
        //           RootScaffold.stateKey.currentState?.openDrawer();
        //         },
        //       )
        //     : null,
        title: const HomeTitle(),
        actions: [
          // IconButton(
          //     onPressed: () => const QuickSettingsRoute().push(context),
          //     icon: const Icon(Icons.tune_rounded),
          //     material: (context, platform) => MaterialIconButtonData(
          //           tooltip: t.config.quickSettings,
          //         )),
          // IconButton(
          //     onPressed: () => const AddProfileRoute().push(context),
          //     icon: const Icon(Icons.add_circle_rounded),
          //     material: (context, platform) => MaterialIconButtonData(
          //           tooltip: t.profile.add.buttonText,
          //         )),
          // wider than a phone, the side menu has it
          if (ref.watch(serviceRunningProvider) && (ref.watch(isMobileBreakpointProvider) ?? true))
            IconButton(
              tooltip: t.pages.connections.title,
              icon: const Icon(Icons.swap_vert_rounded),
              onPressed: () => context.goNamed('connections'),
            ),
          IconButton(
            tooltip: t.pages.leakTest.title,
            icon: const Icon(Icons.water_drop_outlined),
            onPressed: () => context.goNamed('leakTest'),
          ),
          Semantics(
            key: const ValueKey("profile_add_button"),
            label: t.pages.profiles.add,
            child: IconButton(
              icon: Icon(Icons.add_rounded, color: theme.colorScheme.primary),
              onPressed: () => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(),
            ),
          ),
          const Gap(8),
        ],
      ),
      // The sky and the map are drawn once into their own layer: a ripple or a label changing on
      // the page no longer redraws the whole map image under it.
      body: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                // A sky behind the connect button, as at an eclipse: in dark mode a touch lighter round
                // the button, fading to the theme's own dark; in light mode brightest there, a touch
                // darker towards the edges. Both barely there, centred on where the button sits.
                gradient: theme.brightness == Brightness.dark
                    ? RadialGradient(
                        center: const Alignment(0, -.15),
                        radius: .85,
                        colors: [
                          Colors.white.withValues(alpha: .045),
                          Colors.white.withValues(alpha: .015),
                          Colors.white.withValues(alpha: 0),
                        ],
                        stops: const [0, .45, 1],
                      )
                    // one smooth fall from the centre: the dark band that followed the light one drew a
                    // visible ring round the button, sharpest where the renderer does not dither
                    : RadialGradient(
                        center: const Alignment(0, -.15),
                        radius: 1.1,
                        colors: [
                          Colors.white.withValues(alpha: .4),
                          Colors.white.withValues(alpha: .12),
                          Colors.white.withValues(alpha: 0),
                        ],
                        stops: const [0, .45, 1],
                      ),
                image: DecorationImage(
                  image: const AssetImage('assets/images/world_map.png'), // Replace with your image path
                  fit: BoxFit.cover,
                  opacity: 0.09,
                  colorFilter: theme.brightness == Brightness.dark
                      ? ColorFilter.mode(Colors.white.withValues(alpha: .15), BlendMode.srcIn) //
                      : ColorFilter.mode(
                          Colors.grey.withValues(alpha: 1),
                          BlendMode.srcATop,
                        ), // Apply white tint in dark mode
                ),
              ),
            ),
          ),
          // Wide layouts have no bottom navigation bar, so the body reaches the system bar. The
          // content and the tabs keep clear of the gesture/navigation bar (a tablet, a desktop
          // window) while the sky and the map behind them still reach the edge. On phones the
          // shell's navigation bar already removes the bottom padding, so this adds nothing there.
          SafeArea(
            top: false,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 600, // Set the maximum width here
                    ),
                    // The page does not move under the finger: no bounce (iOS) or stretch (Android) when it
                    // fits the screen. It still scrolls, without them, when it does not (a small screen or a
                    // large font).
                    child: ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
                      child: CustomScrollView(
                        physics: const ClampingScrollPhysics(),
                        slivers: [
                          // switch (activeProfile) {
                          // AsyncData(value: final profile?) =>
                          MultiSliver(
                            children: [
                              // const Gap(100),
                              switch (activeProfile) {
                                AsyncData(value: final profile?) => ProfileTile(
                                  profile: profile,
                                  isMain: true,
                                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                ),
                                _ => const Text(""),
                              },
                              const SliverToBoxAdapter(child: SwitchProfileHint()),
                              const SliverToBoxAdapter(child: ForwardingCard()),
                              const SliverFillRemaining(
                                hasScrollBody: false,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [ConnectionButton(), ActiveProxyDelayIndicator()],
                                      ),
                                    ),
                                    ActiveProxyFooter(),
                                    Gap(32),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          // AsyncData() => switch (hasAnyProfile) {
                          //     AsyncData(value: true) => const EmptyActiveProfileHomeBody(),
                          //     _ => const EmptyProfilesHomeBody(),
                          //   },
                          // AsyncError(:final error) => SliverErrorBodyPlaceholder(t.presentShortError(error)),
                          // _ => const SliverToBoxAdapter(),
                          // },
                        ],
                      ),
                    ),
                  ),
                ),
                if (ref.watch(hasAnyProfileProvider).value ?? false)
                  Positioned(
                    right: 0,
                    left: 0,
                    bottom: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      // tabs of either height stand on the bottom edge
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // in proxy mode, a smaller tab beside this one on how to point apps at the proxy
                        const Flexible(child: LocalProxyHint()),
                        Material(
                          color: theme.colorScheme.primaryContainer,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                          child: InkWell(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                            ),
                            onTap: () => ref.read(bottomSheetsNotifierProvider.notifier).showQuickSettings(),
                            child: Container(
                              height: 32,
                              padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(t.pages.home.quickSettings),
                                  const Gap(4),
                                  const Icon(Icons.arrow_drop_up_rounded, size: 16),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The logo, the app's name and its version, at the top of the home page.
class HomeTitle extends ConsumerWidget {
  const HomeTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    return Row(
      // the name's letters and the logo stand on one line (centred, the name was some pixels higher)
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        // Both sides: bootstrap precaches the SVG (#2800), but when that fails or times out it is
        // decoded after the first frame, and until then flutter_svg lays out an empty box of the
        // given size. With the height alone that box had no width, so the title moved right when
        // the logo arrived (#2789).
        // In a text of its own: only a text has a baseline for the row to align.
        Text.rich(
          WidgetSpan(
            alignment: PlaceholderAlignment.aboveBaseline,
            baseline: TextBaseline.alphabetic,
            child: Transform.translate(
              // the drawing ends 1.6 of its 64 units above the bottom of its box
              offset: const Offset(0, 24 * 1.6 / 64),
              child: Assets.images.logo.svg(width: 24, height: 24),
            ),
          ),
          textScaler: TextScaler.noScaling,
        ),
        const Gap(8),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: t.common.appTitle),
              const TextSpan(text: " "),
              const WidgetSpan(child: AppVersionLabel(), alignment: PlaceholderAlignment.middle),
            ],
          ),
        ),
      ],
    );
  }
}

class AppVersionLabel extends HookConsumerWidget {
  const AppVersionLabel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);

    final version = ref.watch(appInfoProvider).requireValue.presentVersion;
    if (version.isBlank) return const SizedBox();

    return Semantics(
      label: t.common.version,
      button: false,
      child: Container(
        decoration: BoxDecoration(color: theme.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(4)),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Text(
          version,
          textDirection: TextDirection.ltr,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSecondaryContainer),
        ),
      ),
    );
  }
}
