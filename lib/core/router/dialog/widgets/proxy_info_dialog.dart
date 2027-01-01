import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/chain/notifier/active_chain.dart';
import 'package:hiddify/features/chain/notifier/chain_profile_notifier.dart';
import 'package:hiddify/features/profile/data/profile_data_providers.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/active/ip_widget.dart';
import 'package:hiddify/features/proxy/data/proxy_data_providers.dart';
import 'package:hiddify/features/proxy/data/single_proxy_config.dart';
import 'package:hiddify/features/proxy/keep_top/keep_top.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_notifier.dart';
import 'package:hiddify/features/proxy/service_check/service_check_dialog.dart';
import 'package:hiddify/features/proxy/widget/insecure_proxy.dart';
import 'package:hiddify/features/proxy/widget/server_upgrade.dart';
import 'package:hiddify/features/proxy/widget/transfer_check.dart';
import 'package:hiddify/features/proxy/widget/upload_speed.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/settings/widget/preference_tile.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// With keep top on for the profile it is of, the active one or a chain hop's: whether this proxy stays loaded whatever its ping,
/// beside the fastest. The core takes the change at once, without a restart.
class _KeepLoaded extends HookConsumerWidget {
  const _KeepLoaded(this.proxy);

  final OutboundInfo proxy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    // one a chain hop took from another profile is kept by that hop's filter, under its tag there
    final member = chainProfileMemberOf(proxy.tag);
    final hop = member?.hop;
    final tag = member?.tag ?? proxy.tag;
    final profile = hop == null
        ? ref.watch(activeProfileProvider).value
        : ref.watch(chainProfileNotifierProvider(hop)).value?.asHop;
    final busy = useState(false);
    if (profile == null || !profile.keepsTop) return const SizedBox.shrink();
    final info = t.dialogs.proxyInfo;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SwitchListTile.adaptive(
        contentPadding: const EdgeInsetsDirectional.only(start: 4),
        title: Text(info.keepLoaded),
        subtitle: Text(info.keepLoadedBody),
        value: profile.keepTopPinned.contains(tag),
        onChanged: busy.value
            ? null
            : (keep) async {
                busy.value = true;
                try {
                  await ref.read(keepTopNotifierProvider.notifier).setPinned(profile, tag, keep: keep, hop: hop);
                } finally {
                  if (context.mounted) busy.value = false;
                }
              },
      ),
    );
  }
}

/// With the active chain hop running Psiphon, as extra security or unblocker: the country Psiphon
/// exits from, changed in place. The change reconnects, as it does from the chain settings.
class _PsiphonCountry extends ConsumerWidget {
  const _PsiphonCountry(this.proxy);

  final OutboundInfo proxy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final chain = ref.watch(activeChainProvider);
    if (chain.status.isOff() || chain.hopMode != ChainMode.psiphon) return const SizedBox.shrink();
    final isHop = ref.watch(
      mainOutboundsNotifierProvider.select((list) {
        final main = list.value;
        return main != null && main.hasChainHop() && main.chainHop.tag == proxy.tag;
      }),
    );
    if (!isHop) return const SizedBox.shrink();
    final pref = chain.status.isUnblocker()
        ? ConfigOptions.unblockerPsiphonRegion
        : ConfigOptions.extraSecurityPsiphonRegion;
    final region = ref.watch(pref);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: ListTile(
        contentPadding: const EdgeInsetsDirectional.only(start: 4, end: 4),
        leading: const Icon(Icons.place_rounded),
        title: Text(t.dialogs.proxyInfo.changeCountry),
        subtitle: Text(region.present(t)),
        trailing: ChoicePreferenceWidget.flagByTitle(region.present(t), size: 36),
        onTap: () async {
          final selection = await ref
              .read(dialogNotifierProvider.notifier)
              .showSettingPicker<PsiphonRegion>(
                title: t.pages.settings.chain.psiphon.selectServerRegion,
                showFlag: true,
                selected: region,
                options: PsiphonRegion.values,
                getTitle: (e) => e.present(t),
                onReset: ref.read(pref.notifier).reset,
              );
          if (selection == null || selection == region) return;
          await ref.read(pref.notifier).update(selection);
        },
      ),
    );
  }
}

/// A proxy at a glance: who it is and where it leads, then its ping, upload and download speed,
/// each tested on a tap. The values follow the core while the dialog is open.
class ProxyInfoDialog extends ConsumerWidget with PresLogger {
  const ProxyInfoDialog({super.key, required this.outboundInfo});

  final OutboundInfo outboundInfo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    // the proxy as the core reports it now, so a test's result shows: from the proxies list, or, for
    // the home card's server and chain hop, which that list may not hold, from the main list
    final proxy =
        ref.watch(
          proxiesOverviewNotifierProvider.select(
            (list) => list.value?.items.where((e) => e.tag == outboundInfo.tag).firstOrNull,
          ),
        ) ??
        ref.watch(
          mainOutboundsNotifierProvider.select((list) {
            final main = list.value;
            if (main == null) return null;
            if (main.hasChainHop() && main.chainHop.tag == outboundInfo.tag) return main.chainHop;
            return main.items.expand((group) => group.items).where((e) => e.tag == outboundInfo.tag).firstOrNull;
          }),
        ) ??
        outboundInfo;
    // an encrypted profile's proxies are run, never edited, shared or copied
    bool isLocked(ProfileEntity profile) => ref.watch(profileLockProvider(profile)).value?.isProtected ?? true;
    final active = ref.watch(activeProfileProvider).value;
    // a proxy a chain hop took from another profile is that one's
    final member = chainProfileMemberOf(proxy.tag);
    final hopProfile = member == null ? null : ref.watch(chainProfileNotifierProvider(member.hop)).value;
    final locked =
        (active != null && isLocked(active)) || (member != null && (hopProfile == null || isLocked(hopProfile)));
    final canShare = !locked && _canShare(proxy);
    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      title: _Header(proxy),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutboundInfoWidget(outboundInfo: proxy),
              _PsiphonCountry(proxy),
              if (canShare) _KeepLoaded(proxy),
            ],
          ),
        ),
      ),
      // One row, not an OverflowBar of two children: on a 360-wide phone the bar wraps Close
      // onto the next line. Four labelled buttons don't fit either (#2855).
      actionsPadding: const EdgeInsets.fromLTRB(8, 0, 12, 12),
      actions: [
        Row(
          children: [
            if (!const {'direct', 'block', 'dns'}.contains(proxy.type.toLowerCase()))
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => ServiceCheckDialog.show(
                  context,
                  tag: proxy.tag,
                  name: proxy.isGroup ? groupDisplayName(proxy.tagDisplay, t) : proxy.tagDisplay,
                ),
                icon: const Icon(Icons.fact_check_outlined),
                tooltip: t.dialogs.proxyInfo.services,
              ),
            if (canShare) ...[
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _edit(context, ref, proxy),
                icon: const Icon(Icons.edit_rounded),
                tooltip: t.pages.proxies.single.edit,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => _share(ref, proxy),
                icon: const Icon(Icons.ios_share_rounded),
                tooltip: t.pages.proxies.single.share,
              ),
            ],
            const Spacer(),
            TextButton(onPressed: context.pop, child: Text(t.common.close)),
          ],
        ),
      ],
    );
  }

  /// A proxy of the profile, not a group or one of the app's own outbounds.
  static bool _canShare(OutboundInfo proxy) =>
      !proxy.isGroup && !isHiddenTag(proxy.tag) && !const {'direct', 'block', 'dns'}.contains(proxy.type.toLowerCase());

  static String _name(OutboundInfo proxy) => baseTag(proxy.tagDisplay.isNotEmpty ? proxy.tagDisplay : proxy.tag);

  /// The config of [proxy] alone, from the saved profile it comes from.
  Future<String> _loadConfig(WidgetRef ref, OutboundInfo proxy) => RunningProxyConfig(
    profiles: ref.read(profileRepositoryProvider).requireValue,
    proxies: ref.read(proxyRepositoryProvider),
    activeProfile: () => ref.read(activeProfileProvider.future),
    chainProfile: (hop) => ref.read(chainProfileNotifierProvider(hop).future),
  ).load(proxy.tag);

  Future<void> _share(WidgetRef ref, OutboundInfo proxy) async {
    final t = ref.read(translationsProvider).requireValue;
    await ref
        .read(dialogNotifierProvider.notifier)
        .showShareProxy(
          name: _name(proxy),
          loadConfig: () async {
            try {
              return await _loadConfig(ref, proxy);
            } catch (e, stackTrace) {
              // the dialog shows only that it failed
              loggy.warning('making the config of proxy [${proxy.tag}] failed', e, stackTrace);
              rethrow;
            }
          },
          title: t.pages.proxies.single.shareTitle,
          configHint: t.pages.proxies.single.configHint,
        );
  }

  /// Copies [proxy] to a new local profile and opens it in the profile editor: a proxy of a
  /// subscription is replaced on its next update, so it is not edited in place.
  Future<void> _edit(BuildContext context, WidgetRef ref, OutboundInfo proxy) async {
    final t = ref.read(translationsProvider).requireValue;
    final strings = t.pages.proxies.single;
    final notifications = ref.read(inAppNotificationControllerProvider);
    final router = GoRouter.of(context);
    final name = _name(proxy);
    final confirmed = await ref
        .read(dialogNotifierProvider.notifier)
        .showConfirmation(
          title: strings.editTitle,
          message: strings.editMsg(name: name),
          icon: Icons.edit_rounded,
          positiveBtnTxt: strings.editConfirm,
        );
    if (!confirmed) return;
    final String id;
    try {
      final config = await _loadConfig(ref, proxy);
      id = await ref
          .read(profileRepositoryProvider)
          .requireValue
          .addLocal(config, userOverride: UserOverride(name: name))
          .getOrElse((failure) => throw failure)
          .run();
    } catch (e, stackTrace) {
      loggy.warning('copying proxy [${proxy.tag}] to a profile failed', e, stackTrace);
      notifications.showErrorToast(strings.failed);
      return;
    }
    if (context.mounted) context.pop();
    notifications.showSuccessToast(strings.savedAsProfile(name: name));
    router.goNamed('profileDetails', pathParameters: {'id': id});
  }
}

/// The flag, the name, and what the proxy is and how it stands.
class _Header extends ConsumerWidget {
  const _Header(this.proxy);

  final OutboundInfo proxy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final (String status, Color color) = switch (proxy.status) {
      Status.CONNECTING => (t.pages.proxies.status.connecting, s.primary),
      Status.REGISTERING => (t.pages.proxies.status.registering, s.primary),
      Status.SEARCHING => (t.pages.proxies.status.searching, s.primary),
      Status.RECONNECTING => (t.pages.proxies.status.reconnecting, dark ? Colors.orange : Colors.deepOrange),
      // an invalid config never carries traffic, though a core may still call it ready
      _ when proxy.status == Status.FAILED || proxy.isInvalid => (t.pages.proxies.status.failed, s.error),
      _ => (t.pages.proxies.status.ready, dark ? Colors.lightGreen : Colors.green.shade700),
    };
    return Row(
      children: [
        // whose country, as the proxies page shows it: the server's and the exit's when they differ
        proxyCountryFlag(proxy.flagCountries(ref.watch(proxyFlagNotifierProvider)), size: 48),
        const Gap(12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(
                proxy.isGroup ? groupDisplayName(proxy.tagDisplay, t) : proxy.tagDisplay,
                maxLines: 2,
                style: theme.textTheme.titleMedium,
              ),
              const Gap(6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  // how it stands first, then what it is
                  _Chip(text: status, color: color, dot: true),
                  if (proxy.typeWithoutStatus.isNotEmpty)
                    _Chip(text: proxy.typeWithoutStatus, color: s.onSurfaceVariant),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.color, this.dot = false});

  final String text;
  final Color color;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: .14), borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const Gap(5),
          ],
          // a long type, such as why a config could not be read, wraps whole and can be copied
          Flexible(
            child: SelectableText(
              text,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, letterSpacing: .3),
            ),
          ),
        ],
      ),
    );
  }
}

/// Why the proxy failed, when the core says, then where it leads, then its speeds.
class OutboundInfoWidget extends ConsumerWidget {
  const OutboundInfoWidget({super.key, required this.outboundInfo});

  final OutboundInfo outboundInfo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final info = t.dialogs.proxyInfo;
    final theme = Theme.of(context);
    final proxy = outboundInfo;
    final ip = proxy.ipinfo;
    // where its server is, beside where it exits, as the flag in the header may show it (#2837)
    final serverCountry = proxy.serverInfo?.countryCode ?? '';
    final server = proxy.host.isEmpty ? '' : (proxy.port == 0 ? proxy.host : '${proxy.host}:${proxy.port}');
    final rows = [
      if (ip.ip.isNotEmpty) (Icons.public_rounded, info.ip, ip.ip),
      if (serverCountry.isNotEmpty) (Icons.flag_outlined, t.pages.proxies.ipInfo.serverCountry, serverCountry),
      if (ip.countryCode.isNotEmpty)
        (
          Icons.flag_outlined,
          serverCountry.isEmpty ? info.country : t.pages.proxies.ipInfo.exitCountry,
          ip.countryCode,
        ),
      if (ip.org.isNotEmpty) (Icons.business_outlined, info.organization, ip.org),
      if (server.isNotEmpty) (Icons.dns_outlined, info.server, server),
      if (proxy.hasTransferCheck())
        (Icons.speed_rounded, t.pages.proxies.speedCheck.title, transferCheckText(context, t, proxy.transferCheck)),
      if (proxy.tag != proxy.tagDisplay) (Icons.sell_outlined, info.fullTag, proxy.tag),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (proxy.error.isNotEmpty || proxy.fieldErrors.isNotEmpty) ...[_Errors(proxy), const Gap(12)],
        if (proxy.isNotSecure) ...[InsecureProxyNote(proxy), const Gap(12)],
        if (proxy.needsServerUpgrade) ...[ServerUpgradeNote(proxy.needsUpgrade), const Gap(12)],
        if (rows.isNotEmpty) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                for (final (i, (icon, title, value)) in rows.indexed) ...[
                  if (i > 0)
                    Divider(height: 1, indent: 40, color: theme.colorScheme.outlineVariant.withValues(alpha: .5)),
                  _InfoRow(icon: icon, title: title, value: value),
                ],
              ],
            ),
          ),
          const Gap(18),
        ],
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4),
          child: Text(
            info.speed,
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant, letterSpacing: .3),
          ),
        ),
        const Gap(8),
        _Speeds(proxy),
      ],
    );
  }
}

/// The core's error when a REALITY server did not accept the client and answered as its
/// camouflage site (hiddify-sing-box common/tls/h_reality_rejected.go): the link is out of date
/// or the device clock is off, which users read as a certificate or DNS problem (#2729).
bool _isRealityRejected(String error) =>
    error.contains('did not accept this client and answered as its camouflage site');

/// What is wrong with the proxy: why its last URL test failed or it is not ready, and each field of its link
/// that could not be read, which a proxy that works may have too.
class _Errors extends ConsumerWidget {
  const _Errors(this.proxy);

  final OutboundInfo proxy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final info = t.dialogs.proxyInfo;
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final reason = proxy.error;
    final items = [
      if (reason.isNotEmpty)
        (
          title: info.error,
          note: switch (reason) {
            _ when _isRealityRejected(reason) => info.realityRejected,
            _ when proxy.refusedByPsiphon => info.psiphonRefused,
            _ => null,
          },
          reason: reason,
        ),
      for (final field in proxy.fieldErrors) (title: field.name, note: info.fieldNotRead, reason: field.reason),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(color: s.errorContainer.withValues(alpha: .6), borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline_rounded, size: 18, color: s.onErrorContainer),
                const Gap(8),
                Expanded(
                  child: Text(info.errors, style: theme.textTheme.titleSmall?.copyWith(color: s.onErrorContainer)),
                ),
                IconButton(
                  tooltip: t.common.addToClipboard,
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  color: s.onErrorContainer,
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    final text = [
                      if (reason.isNotEmpty) reason,
                      for (final field in proxy.fieldErrors) '${field.name}: ${field.reason}',
                    ].join('\n');
                    await Clipboard.setData(ClipboardData(text: text));
                    ref
                        .read(inAppNotificationControllerProvider)
                        .showSuccessToast(t.common.msg.export.clipboard.success);
                  },
                ),
              ],
            ),
            for (final (i, item) in items.indexed)
              Padding(
                padding: EdgeInsetsDirectional.only(top: i == 0 ? 0 : 12, end: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, style: theme.textTheme.labelLarge?.copyWith(color: s.onErrorContainer)),
                    if (item.note case final note?)
                      Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 4),
                        child: Text(note, style: theme.textTheme.bodyMedium?.copyWith(color: s.onErrorContainer)),
                      ),
                    // the core's own words, left to right: they are English and full of addresses
                    SelectableText(
                      item.reason,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall?.copyWith(color: s.onErrorContainer, fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 18, color: s.primary),
          const Gap(10),
          Text(title, style: theme.textTheme.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
          const Gap(12),
          Expanded(
            child: SelectableText(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ping, upload and download, side by side; a tap on one tests it, a long press on a speed sets how
/// much its test moves. A group's speeds are those of the proxy it uses, tested from that proxy.
class _Speeds extends ConsumerWidget {
  const _Speeds(this.proxy);

  final OutboundInfo proxy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final info = t.dialogs.proxyInfo;
    final notifier = ref.read(proxiesOverviewNotifierProvider.notifier);
    final dark = Theme.of(context).brightness == Brightness.dark;
    // a ping from the previous run comes only as the sort delay until this run tests the proxy
    final pingCached = proxy.urlTestDelay == 0 && proxy.sortDelay > 0;
    final delay = pingCached ? proxy.sortDelay : proxy.urlTestDelay;
    final pingColor = switch (delay) {
      < 800 => dark ? Colors.lightGreen : Colors.green,
      < 1500 => dark ? Colors.orange : Colors.deepOrangeAccent,
      _ => dark ? Colors.redAccent : Colors.red,
    };

    Widget speed({required bool download}) {
      final value = (download ? proxy.downloadSpeed : proxy.uploadSpeed).toInt();
      return _SpeedTile(
        icon: download ? Icons.vertical_align_bottom_rounded : Icons.vertical_align_top_rounded,
        label: download ? info.download : info.upload,
        value: value > 0 ? formatMbps(value) : null,
        unit: 'Mbps',
        color: value > 0 ? uploadSpeedColor(context, value) : null,
        failed: value < 0,
        cached: download ? proxy.downloadSpeedCached : proxy.uploadSpeedCached,
        testing: download ? proxy.downloadTesting : proxy.uploadTesting,
        queued: download ? proxy.downloadQueued : proxy.uploadQueued,
        queuedLabel: t.pages.proxies.upload.queued,
        hint: proxy.isGroup ? null : info.tapToTest,
        onTap: proxy.isGroup
            ? null
            : () => download ? notifier.downloadTest(proxy.tag) : notifier.uploadTest(proxy.tag),
        onLongPress: () => chooseUploadTestSize(ref),
      );
    }

    return Row(
      children: [
        Expanded(
          child: _SpeedTile(
            icon: Icons.wifi_rounded,
            label: info.ping,
            value: delay > 0 && delay < 65000 ? '$delay' : null,
            unit: 'ms',
            color: pingColor,
            failed: delay >= 65000 && !pingCached,
            cached: pingCached,
            hint: info.tapToTest,
            onTap: () => notifier.urlTest(proxy.tag),
          ),
        ),
        const Gap(8),
        Expanded(child: speed(download: false)),
        const Gap(8),
        Expanded(child: speed(download: true)),
      ],
    );
  }
}

/// One measure: its icon and name, then the value in its color, a spinner while it is tested, an
/// hourglass while its test waits for its turn ([queued]), or what a tap does before the first test.
/// A value from an earlier run ([cached]) is faded, as in the proxy list, until a test of this run
/// replaces it.
class _SpeedTile extends StatelessWidget {
  const _SpeedTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    required this.failed,
    this.cached = false,
    this.testing = false,
    this.queued = false,
    this.queuedLabel,
    this.hint,
    this.onTap,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String unit;
  final Color? color;
  final bool failed;
  final bool cached;
  final bool testing;

  /// the test waits for its turn: the core measures a few proxies at once
  final bool queued;
  final String? queuedLabel;
  final String? hint;

  static const _cachedOpacity = .45;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final tint = failed ? s.error : (value != null ? color! : s.primary);
    final old = cached && value != null;
    final Widget reading = switch ((testing, value, failed)) {
      (true, _, _) => SizedBox.square(
        key: const ValueKey('testing'),
        dimension: 22,
        child: CircularProgressIndicator(strokeWidth: 2.4, color: s.primary),
      ),
      _ when queued => Semantics(
        key: const ValueKey('queued'),
        label: queuedLabel,
        child: SpeedTestQueuedIcon(size: 22, color: s.primary),
      ),
      // a long reading shrinks to fit the tile
      (_, final value?, _) => Opacity(
        key: ValueKey((value, old)),
        opacity: old ? _cachedOpacity : 1,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tint,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                TextSpan(
                  text: ' $unit',
                  style: theme.textTheme.labelSmall?.copyWith(color: s.onSurfaceVariant),
                ),
              ],
            ),
            textDirection: TextDirection.ltr,
          ),
        ),
      ),
      (_, _, true) => Icon(Icons.close_rounded, key: const ValueKey('failed'), size: 24, color: s.error),
      _ => Text(
        hint ?? '—',
        key: const ValueKey('hint'),
        textAlign: TextAlign.center,
        style: theme.textTheme.labelSmall?.copyWith(color: s.primary, letterSpacing: .3),
      ),
    };
    return Material(
      color: Color.alphaBlend(
        tint.withValues(alpha: old ? .06 : (value != null || failed ? .12 : .06)),
        s.surfaceContainerHigh,
      ),
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: testing || queued ? null : onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 15, color: old ? tint.withValues(alpha: _cachedOpacity) : tint),
                  const Gap(4),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(color: s.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const Gap(8),
              SizedBox(
                height: 30,
                child: Center(
                  child: AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: reading),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
