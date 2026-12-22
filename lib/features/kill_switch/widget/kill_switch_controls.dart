import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/widget/ambient_motion.dart';
import 'package:hiddify/core/widget/sliding_text.dart';
import 'package:hiddify/features/kill_switch/data/kill_switch_firewall.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_warning_dialog.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/hiddify_core_service_provider.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show ProviderListenable;
import 'package:material_ui/material_ui.dart';

/// The kill switch's colour: a deep rose, apart from extra security's green and the unblocker's
/// orange next to it in the quick settings.
const killSwitchColor = Color(0xFFE5484D);

/// Reads a provider: [WidgetRef.read] on a page, [Ref.read] where no page asks (a tap on a home
/// screen widget).
typedef ProviderReader = T Function<T>(ProviderListenable<T> provider);

/// Turns the kill switch on, after the user has read what it means and agreed, or off.
///
/// On, a proxy mode becomes VPN mode, so every page shows the mode the core runs in.
Future<void> setKillSwitch(WidgetRef ref, bool on) => setKillSwitchWith(ref.read, on);

/// [setKillSwitch] for a caller without a [WidgetRef]: the same warning, mode and firewall steps.
Future<void> setKillSwitchWith(ProviderReader read, bool on) async {
  if (on) {
    final agreed = await read(dialogNotifierProvider.notifier).show<bool>(const KillSwitchWarningDialog());
    if (agreed != true) return;
    if (!{ServiceMode.tun, ServiceMode.router}.contains(read(ConfigOptions.serviceMode))) {
      await read(ConfigOptions.serviceMode.notifier).update(ServiceMode.tun);
    }
  }
  await read(ConfigOptions.killSwitch.notifier).update(on);
  await _systemFollows(read);
  // off: no start tells the privileged core, so its firewall rule goes now
  if (!on) await _releaseFirewall(read);
}

/// Turns the kill switch's firewall rule on or off; off, the rule goes at once.
Future<void> setKillSwitchFirewall(WidgetRef ref, bool on) async {
  await ref.read(ConfigOptions.killSwitchFirewall.notifier).update(on);
  if (!on) await _releaseFirewall(ref.read);
}

/// Lets the local network through the kill switch, or not.
Future<void> setKillSwitchAllowLan(WidgetRef ref, bool allow) async {
  await ref.read(ConfigOptions.killSwitchAllowLan.notifier).update(allow);
  await _systemFollows(ref.read);
}

/// Sends Apple's push notifications through the VPN, or not (iOS). It works only with the kill
/// switch, so turning it on while that is off turns the kill switch on, after its warning.
Future<void> setKillSwitchApplePush(ProviderReader read, bool on) async {
  final applePush = read(ConfigOptions.killSwitchApplePush.notifier);
  final before = read(ConfigOptions.killSwitchApplePush);
  // before the kill switch, so a running connection takes both in one change
  await applePush.update(on);
  if (on && !read(ConfigOptions.killSwitch)) {
    await setKillSwitchWith(read, true);
    if (!read(ConfigOptions.killSwitch)) await applePush.update(before);
  } else {
    await _systemFollows(read);
  }
}

/// Lets the user's routing (the region and its bypass rule) apply under the kill switch, after the
/// user has read that the sites it sends direct see their own IP, or not.
Future<void> setKillSwitchCustomRouting(WidgetRef ref, bool on) async {
  // read before the dialog: the page, and its ref, may be gone by the time the user answers
  final customRouting = ref.read(ConfigOptions.killSwitchCustomRouting.notifier);
  if (on) {
    final w = ref.read(translationsProvider).requireValue.pages.killSwitch.customRoutingWarning;
    final agreed = await ref
        .read(dialogNotifierProvider.notifier)
        .showConfirmation(title: w.title, message: w.msg, icon: Icons.warning_amber_rounded, positiveBtnTxt: w.confirm);
    if (!agreed) return;
  }
  await customRouting.update(on);
}

/// Apple's VPN profile follows the kill switch at once (includeAllNetworks), so a tunnel that is
/// down stops holding the traffic back as soon as the user turns it off.
Future<void> _systemFollows(ProviderReader read) => read(hiddifyCoreServiceProvider).core.killSwitchChanged(
  on: read(ConfigOptions.killSwitch),
  allowLan: read(ConfigOptions.killSwitchAllowLan),
  applePush: read(ConfigOptions.killSwitchApplePush),
);

/// Removes the firewall rule, with the administrator prompt if the service does not answer; when
/// even that fails (the prompt cancelled, the service down), offers to try again until the user
/// stops asking: the user never has to remove the rule by hand. The reconciler keeps trying meanwhile.
Future<void> _releaseFirewall(ProviderReader read) async {
  final release = read(killSwitchFirewallReleaseProvider);
  while (!await release(elevate: true)) {
    final k = read(translationsProvider).requireValue.pages.killSwitch.releaseFailed;
    final again = await read(
      dialogNotifierProvider.notifier,
    ).showConfirmation(title: k.title, message: k.msg, positiveBtnTxt: k.retry);
    if (!again) return;
  }
}

/// The kill switch in the quick settings, a row like extra security and the unblocker above it: a
/// shield that closes and lights up while on, one line under the title (what it does while off;
/// while on, its hints in turn), and a switch. Shown while on, or when the user keeps it there.
class KillSwitchQuickRow extends HookConsumerWidget {
  const KillSwitchQuickRow({super.key, this.divider = true});

  /// Whether a divider goes above the row: none when it is the sheet's only row.
  final bool divider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(translationsProvider).requireValue.pages.killSwitch;
    final theme = Theme.of(context);
    final on = ref.watch(ConfigOptions.killSwitch);
    final shown = on || ref.watch(ConfigOptions.killSwitchInQuickSettings);

    // the hints turn slowly, only while on and seen
    final tips = [
      k.tipBlocks,
      if (ref.watch(ConfigOptions.killSwitchHold)) k.tipHold,
      if (ref.watch(ConfigOptions.killSwitchCustomRouting)) k.tipCustomRouting else k.tipStrict,
    ];
    final tip = useState(0);
    useEffect(() {
      tip.value = 0;
      if (!on || !shown) return null;
      final timer = Timer.periodic(const Duration(seconds: 5), (_) {
        if (appSeen.value) tip.value = (tip.value + 1) % tips.length;
      });
      return timer.cancel;
    }, [on, shown]);
    if (!shown) return const SizedBox.shrink();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (divider) const Divider(height: 2, thickness: 2),
        ListTile(
          // the same 22 px slot and 1.15 scale as the chain rows above, so the titles line up and the
          // icons look as big; no disc, its colour shows it is on (#2984)
          leading: Transform.scale(
            scale: 1.15,
            child: SizedBox.square(
              dimension: 22,
              child: Center(child: KillSwitchIcon(on: on, size: 20, disc: false)),
            ),
          ),
          title: Text(k.title),
          subtitle: SlidingText(
            on ? tips[tip.value % tips.length] : k.subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: on ? killSwitchColor : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          onTap: () => setKillSwitch(ref, !on),
          trailing: Switch.adaptive(
            value: on,
            activeTrackColor: killSwitchColor,
            onChanged: (value) => setKillSwitch(ref, value),
          ),
        ),
      ],
    );
  }
}

/// An open shield, grey, while off; on, it closes with a check, in the kill switch's colour on a
/// soft disc of it.
class KillSwitchIcon extends StatelessWidget {
  const KillSwitchIcon({super.key, required this.on, this.size = 24, this.disc = true});
  final bool on;
  final double size;

  /// Whether a rose disc (1.5x the glyph) is drawn around the glyph while on. A list row leaves it
  /// out: there the glyph must look as big as the other rows' icons, and its colour shows it is on.
  final bool disc;

  static const _duration = Duration(milliseconds: 320);

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final glyph = AnimatedSwitcher(
      duration: _duration,
      switchInCurve: Curves.easeOutBack,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => ScaleTransition(
        scale: Tween(begin: .6, end: 1.0).animate(animation),
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: Icon(
        // a globe cut off, not a shield: the shield is extra security's; the power button is connect
        Icons.public_off_rounded,
        key: ValueKey(on),
        size: size,
        color: on ? killSwitchColor : muted,
      ),
    );
    if (!disc) return SizedBox.square(dimension: size, child: glyph);
    return AnimatedContainer(
      duration: _duration,
      curve: Curves.easeOutCubic,
      width: size * 1.5,
      height: size * 1.5,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? killSwitchColor.withValues(alpha: .16) : Colors.transparent,
      ),
      child: glyph,
    );
  }
}
