import 'package:dartx/dartx.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:humanizer/humanizer.dart';
import 'package:material_ui/material_ui.dart';

/// Auto select: the goal the server is picked for, and how often the servers are tested, on one
/// page (#2522). It replaces the default proxy and balancer strategy settings of the routing page
/// and the URL test interval of the general page.
class AutoSelectPage extends ConsumerWidget {
  const AutoSelectPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final a = t.pages.settings.autoSelect;
    final theme = Theme.of(context);
    final mode = ref.watch(ConfigOptions.defaultProxy);
    return Scaffold(
      appBar: AppBar(title: Text(a.title)),
      body: ListView(
        children: [
          _Header(a.goal),
          RadioGroup<DefaultProxy>(
            groupValue: mode,
            onChanged: (value) async {
              if (value == null) return;
              await ref.read(mainOutboundsNotifierProvider.notifier).chooseAutoMode(value);
            },
            child: Column(
              children: [
                for (final choice in DefaultProxy.values)
                  RadioListTile<DefaultProxy>.adaptive(
                    value: choice,
                    secondary: Icon(choice.icon),
                    title: Text(choice.present(t)),
                    subtitle: Text(choice.describe(t)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(a.manualNote, style: theme.textTheme.bodySmall),
          ),
          const Divider(),
          const _CheckIntervalTile(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(a.jitterNote, style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary)),
    );
  }
}

/// How often the servers are tested: the user's choice, else the goal's default, which the
/// subtitle says.
class _CheckIntervalTile extends ConsumerWidget {
  const _CheckIntervalTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final a = t.pages.settings.autoSelect;
    final interval = ref.watch(ConfigOptions.checkInterval);
    final mode = ref.watch(ConfigOptions.defaultProxy);
    String present(Duration value) => value.toApproximateTime(isRelativeToNow: false);
    final isDefault = interval == mode.defaultCheckInterval;
    return ListTile(
      title: Text(a.checkInterval),
      subtitle: Text(isDefault ? a.checkIntervalDefault(interval: present(interval)) : present(interval)),
      leading: const Icon(Icons.timer_rounded),
      onTap: () async => await ref
          .read(dialogNotifierProvider.notifier)
          .showSettingSlider(
            title: a.checkInterval,
            initialValue: interval.inMinutes.coerceIn(1, 60).toDouble(),
            // back to the goal's default
            onReset: ref.read(ConfigOptions.urlTestInterval.notifier).reset,
            min: 1,
            max: 60,
            divisions: 59,
            labelGen: (value) => present(Duration(minutes: value.toInt())),
          )
          .then((value) async {
            if (value == null) return;
            await ref.read(ConfigOptions.urlTestInterval.notifier).update(Duration(minutes: value.toInt()));
          }),
    );
  }
}

extension DefaultProxyIcon on DefaultProxy {
  IconData get icon => switch (this) {
    DefaultProxy.lowest => Icons.bolt_rounded,
    DefaultProxy.stable => Icons.anchor_rounded,
    DefaultProxy.spread => Icons.call_split_rounded,
    DefaultProxy.firstAlive => Icons.looks_one_rounded,
    DefaultProxy.gaming => Icons.sports_esports_rounded,
    DefaultProxy.streaming => Icons.live_tv_rounded,
  };
}
