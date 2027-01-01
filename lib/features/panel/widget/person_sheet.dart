import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/router/go_router/go_router_notifier.dart';
import 'package:hiddify/features/common/qr_code_dialog.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/panel/notifier/panel_notifier.dart';
import 'package:hiddify/features/panel/widget/panel_prompts.dart';
import 'package:hiddify/features/panel/widget/person_dialogs.dart';
import 'package:hiddify/features/panel/widget/trust_server_dialog.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/singbox/model/singbox_config_option.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

/// Opens the sheet of the person with that id: their QR code and link, and what can be done with them.
Future<void> showPersonSheet(String id) async {
  final context = rootNavKey.currentContext;
  if (context == null) return;
  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    constraints: BottomSheetConst.boxConstraints,
    builder: (_) => PersonSheet(id: id),
  );
}

class PersonSheet extends HookConsumerWidget {
  const PersonSheet({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.panel;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final user = ref.watch(panelUsersNotifierProvider).value?.where((user) => user.id == id).firstOrNull;
    final running = ref.watch(serviceRunningProvider);
    final status = ref.watch(panelStatusProvider).value;
    final item = status?.traffic.where((item) => item.id == id).firstOrNull;
    final away = useState(false);
    final pagePort = ref.watch(ConfigOptions.panelPagePort);
    if (user == null) return const SizedBox.shrink(); // deleted just now: the sheet closes

    final local = item?.page ?? '';
    final internet = item?.internetPage ?? '';
    final link = internet.isNotEmpty && (away.value || local.isEmpty) ? internet : local;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              PersonAvatar(name: user.name, radius: 24),
              const Gap(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: theme.textTheme.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(
                      text.traffic(
                        upload: (item?.upload.toInt() ?? 0).size(),
                        download: (item?.download.toInt() ?? 0).size(),
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              _Menu(user: user),
            ],
          ),
          const Gap(20),
          if (local.isNotEmpty && internet.isNotEmpty) ...[
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: false, icon: const Icon(Icons.home_rounded), label: Text(text.local)),
                  ButtonSegment(value: true, icon: const Icon(Icons.public_rounded), label: Text(text.internet)),
                ],
                selected: {away.value},
                onSelectionChanged: (value) => away.value = value.first,
              ),
            ),
            const Gap(20),
          ],
          if (link.isEmpty)
            running && pagePortTaken(status, pagePort)
                ? _NoCode(
                    text: '${text.pagePortTaken(port: pagePort)}. ${text.pagePortTakenHint}',
                    action: FilledButton.tonal(
                      onPressed: () => changePagePort(ref, problem: status),
                      child: Text(text.changePort),
                    ),
                  )
                : _NoCode(text: !running ? text.connectFirst : (status == null ? null : text.noNetwork))
          else ...[
            QrCodeImage(link, size: 220),
            const Gap(16),
            Text(text.scanHint, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            const Gap(4),
            Text(
              text.browserHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
            const Gap(16),
            SecurityCode(certificateKey: status!.pageKey),
            const Gap(20),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => SharePlus.instance.share(ShareParams(text: link, subject: text.title)),
                    icon: const Icon(Icons.ios_share_rounded, size: 20),
                    label: Text(text.shareLink),
                  ),
                ),
                const Gap(12),
                IconButton.filledTonal(
                  tooltip: text.copyLink,
                  onPressed: () async {
                    final toasts = ref.read(inAppNotificationControllerProvider);
                    await Clipboard.setData(ClipboardData(text: link));
                    toasts.showSuccessToast(text.copied);
                  },
                  icon: const Icon(Icons.copy_rounded),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Stands where the code comes: loading, or why there is none.
class _NoCode extends StatelessWidget {
  const _NoCode({this.text, this.action});

  final String? text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 200),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(24),
      ),
      child: text == null
          ? const CircularProgressIndicator()
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.qr_code_2_rounded, size: 48, color: theme.colorScheme.onSurfaceVariant),
                const Gap(12),
                Text(text!, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
                if (action case final action?) ...[const Gap(12), action],
              ],
            ),
    );
  }
}

enum _Action { edit, reset, delete }

class _Menu extends ConsumerWidget {
  const _Menu({required this.user});

  final SingboxPanelUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.panel;
    final error = Theme.of(context).colorScheme.error;
    return PopupMenuButton<_Action>(
      onSelected: (action) => _run(context, ref, action),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _Action.edit,
          child: _Item(Icons.edit_outlined, t.common.edit),
        ),
        PopupMenuItem(
          value: _Action.reset,
          child: _Item(Icons.restart_alt_rounded, text.resetTraffic),
        ),
        PopupMenuItem(
          value: _Action.delete,
          child: _Item(Icons.person_remove_outlined, text.remove, color: error),
        ),
      ],
    );
  }

  Future<void> _run(BuildContext context, WidgetRef ref, _Action action) async {
    final text = ref.read(translationsProvider).requireValue.pages.settings.panel;
    final dialogs = ref.read(dialogNotifierProvider.notifier);
    final users = ref.read(panelUsersNotifierProvider.notifier);
    final toasts = ref.read(inAppNotificationControllerProvider);
    try {
      switch (action) {
        case _Action.edit:
          await dialogs.show<SingboxPanelUser>(PersonDialog(user: user));
        case _Action.reset:
          await users.resetTraffic(user.id);
        case _Action.delete:
          final confirmed = await dialogs.showConfirmation(
            title: text.removeTitle(name: user.name),
            message: text.removeMessage,
            positiveBtnTxt: text.remove,
          );
          if (!confirmed) return;
          final navigator = context.mounted ? Navigator.of(context) : null;
          await users.delete(user.id);
          navigator?.pop();
      }
    } catch (e) {
      toasts.showErrorToast(panelErrorText(e));
    }
  }
}

class _Item extends StatelessWidget {
  const _Item(this.icon, this.text, {this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: color),
      const Gap(12),
      Text(text, style: TextStyle(color: color)),
    ],
  );
}
