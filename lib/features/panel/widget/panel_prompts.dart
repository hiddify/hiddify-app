import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/hiddifycore/generated/v2/hcore/hcore.pb.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The ports this device's own servers have, which no other one of them can take.
Set<int> usedPorts(WidgetRef ref) => {
  for (final port in [
    ConfigOptions.mixedPort,
    ConfigOptions.lanSharingPort,
    ConfigOptions.panelPagePort,
    ConfigOptions.panelHysteria2Port,
    ConfigOptions.panelVlessPort,
    ConfigOptions.panelShadowsocksPort,
  ])
    ref.read(port),
};

/// Turns SOCKS and HTTP on for the people of the connection's sharing, once the user knows that it is not secure. Whether
/// it is on then.
Future<bool> turnSocksOn(WidgetRef ref) async {
  final text = ref.read(translationsProvider).requireValue.pages.settings.panel;
  // read now: the page may be gone when the answer comes
  final socks = ref.read(ConfigOptions.panelSocks.notifier);
  final agreed = await ref
      .read(dialogNotifierProvider.notifier)
      .showConfirmation(
        title: text.socksWarningTitle,
        message: text.socksWarning,
        icon: Icons.warning_amber_rounded,
        positiveBtnTxt: text.turnOn,
      );
  if (agreed) await socks.update(true);
  return agreed;
}

/// Asks for another port of the share pages. [problem] is the status that tells that the one of now is taken, if it does.
Future<void> changePagePort(WidgetRef ref, {PanelStatusResponse? problem}) async {
  final port = ref.read(ConfigOptions.panelPagePort.notifier);
  final now = ref.read(ConfigOptions.panelPagePort);
  final answer = await ref
      .read(dialogNotifierProvider.notifier)
      .show<int>(
        PagePortDialog(
          port: now,
          taken: problem != null,
          suggestion: problem != null && problem.freePagePort > 0 ? problem.freePagePort : now,
          used: usedPorts(ref),
        ),
      );
  if (answer != null) await port.update(answer);
}

/// Whether [status] says that the share pages can not be served on [port], the one in use.
bool pagePortTaken(PanelStatusResponse? status, int port) =>
    status != null && status.pageError.isNotEmpty && status.pagePort == port;

/// Pops the new port.
class PagePortDialog extends HookConsumerWidget {
  const PagePortDialog({
    super.key,
    required this.port,
    required this.taken,
    required this.suggestion,
    required this.used,
  });

  final int port;

  /// Another program has [port].
  final bool taken;
  final int suggestion;
  final Set<int> used;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final text = t.pages.settings.panel;
    final controller = useTextEditingController(text: '$suggestion');
    useListenable(controller);
    final value = isPort(controller.text) ? int.tryParse(controller.text) : null;
    final valid = value != null && !used.contains(value);
    void save() {
      if (valid) Navigator.of(context).pop(value);
    }

    return AlertDialog(
      icon: Icon(taken ? Icons.error_outline_rounded : Icons.edit_rounded),
      title: Text(taken ? text.pagePortTaken(port: port) : text.sharePage, textAlign: TextAlign.center),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(taken ? '${text.pagePortTakenHint} ${text.pagePortChange}' : text.pagePortChange),
              const Gap(16),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(labelText: text.port, border: const OutlineInputBorder()),
                onSubmitted: (_) => save(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.cancel)),
        FilledButton(onPressed: valid ? save : null, child: Text(text.changePort)),
      ],
    );
  }
}
