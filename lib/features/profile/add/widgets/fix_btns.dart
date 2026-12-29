import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/add/phone_import/phone_import_panel.dart';
import 'package:hiddify/features/profile/add/profile_files.dart';
import 'package:hiddify/features/profile/add/widgets/widgets.dart';
import 'package:hiddify/features/profile/data/http_proxy_link.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/qr_image/notifier/qr_image_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The file types a profile can be imported from.
const profileFileExtensions = ['txt', 'json', 'yaml', 'yml', 'conf', 'ovpn', 'zip'];

/// Images whose QR codes are read as profiles.
const qrImageExtensions = ['png', 'jpg', 'jpeg', 'bmp', 'gif', 'webp'];

/// Opens the file picker for profile files and QR images; the user may pick several at once.
/// Empty when cancelled.
///
/// On Android and iOS file_picker turns each extension into a system file type (a MIME type,
/// a UTI) and drops the ones the system has none for, such as conf and ovpn, which grays out
/// WireGuard and OpenVPN files. There the picker shows all files; the import reads the
/// content, not the name.
Future<List<PlatformFile>> pickProfileFiles({TargetPlatform? platform}) {
  final filterByExtension = switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => false,
    _ => true,
  };
  return FilePicker.pickFiles(
    type: filterByExtension ? FileType.custom : FileType.any,
    allowedExtensions: filterByExtension ? [...profileFileExtensions, ...qrImageExtensions] : null,
  );
}

/// The pasted [text] as a profile's content. Subscription links alone, whatever space is between and around
/// them, are given one a line, each once: one profile of all their servers. Anything else is returned as it
/// is, and so is a list with an HTTP proxy in it, which is a list of servers.
String pastedContent(String text) {
  final links = LinkParser.list(text);
  if (links.isEmpty || links.any(HttpProxyLink.mayBeProxy)) return text;
  // one link keeps its form: it may name the profile
  if (links.length == 1) return links.single;
  return {for (final link in links) LinkParser.parse(link)!.url}.join('\n');
}

/// What the clipboard holds: a link, several subscription links or a config, or on desktop the image of a
/// QR code. It becomes one profile.
Future<void> addFromClipboard(WidgetRef ref) async {
  final add = ref.read(addProfileNotifierProvider.notifier);
  final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
  if (text.trim().isNotEmpty) return add.addClipboard(pastedContent(text));
  if (!PlatformUtils.isDesktop) {
    final t = ref.read(translationsProvider).requireValue;
    return ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.profiles.addFrom.clipboardNoText);
  }
  final codes = await ref.read(qrImageNotifierProvider.notifier).clipboard();
  if (codes == null) {
    final t = ref.read(translationsProvider).requireValue;
    return ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.profiles.addFrom.clipboardEmpty);
  }
  await _addQrCodes(ref, codes);
}

/// Adds the texts of the QR [codes] in one go: the sheet closes on the first success, and an add
/// started after it would be cancelled with the notifier a minute later.
Future<void> _addQrCodes(WidgetRef ref, List<String> codes) async {
  final add = ref.read(addProfileNotifierProvider.notifier);
  if (codes.length == 1) return add.addClipboard(codes.single);
  final name = ref.read(translationsProvider).requireValue.common.qrCode;
  await add.addFiles([for (final (i, code) in codes.indexed) (name: '$name ${i + 1}', bytes: utf8.encode(code))]);
}

/// The desktop's paste shortcut, as the tooltip names it.
String get pasteShortcut => PlatformUtils.isMacOS ? '⌘V' : 'Ctrl+V';

class FixBtns extends ConsumerWidget {
  const FixBtns({super.key, required this.height, this.canScan = true});
  final double height;

  /// False on a device with no camera to scan a QR code with, such as a TV.
  final bool canScan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;

    final isDesktop = PlatformUtils.isDesktop;
    // the buttons grow together when one needs more than its square
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Gap(AddProfileModalConst.fixBtnsGap),
          FixBtn(
            key: const ValueKey('add_from_clipboard_button'),
            height: height,
            title: t.common.clipboard,
            icon: Icons.content_paste,
            tooltip: isDesktop ? t.pages.profiles.addFrom.clipboardTip(shortcut: pasteShortcut) : null,
            onTap: () => addFromClipboard(ref),
          ),
          const Gap(AddProfileModalConst.fixBtnsGap),
          FixBtn(
            key: const ValueKey('add_from_file_button'),
            height: height,
            title: t.common.file,
            icon: Icons.insert_drive_file,
            tooltip: isDesktop ? t.pages.profiles.addFrom.fileTip : null,
            onTap: () async {
              final picked = await pickProfileFiles();
              if (picked.isEmpty) return;
              final notifier = ref.read(addProfileNotifierProvider.notifier);
              final qrImage = ref.read(qrImageNotifierProvider.notifier);
              // every code of a QR image is added as a text file, in one addFiles with the other
              // files: the sheet closes on the first success, so a separate add would leave the rest
              final files = <ProfileFile>[];
              for (final file in picked) {
                final bytes = await file.readAsBytes();
                if (qrImageExtensions.contains(file.extension?.toLowerCase())) {
                  for (final code in await qrImage.image(bytes)) {
                    files.add((name: file.name, bytes: utf8.encode(code)));
                  }
                } else {
                  files.add((name: file.name, bytes: bytes));
                }
              }
              await notifier.addFiles(files);
            },
          ),
          if (canScan) ...[
            const Gap(AddProfileModalConst.fixBtnsGap),
            FixBtn(
              key: const ValueKey('add_by_qr_code_button'),
              height: height,
              // a desktop has no camera: it reads a code on its screen
              title: isDesktop ? t.pages.profiles.qrImage.button : t.common.qrCode,
              icon: Icons.qr_code_scanner,
              tooltip: isDesktop ? t.pages.profiles.addFrom.screenTip : null,
              onTap: () async {
                if (isDesktop) return _addQrCodes(ref, await ref.read(qrImageNotifierProvider.notifier).screen());
                final add = ref.read(addProfileNotifierProvider.notifier);
                final cr = await ref.read(dialogNotifierProvider.notifier).showQrScanner();
                if (cr == null) return;
                add.addClipboard(cr);
              },
            ),
          ],
          if (isDesktop) ...[
            const Gap(AddProfileModalConst.fixBtnsGap),
            FixBtn(
              key: const ValueKey('add_from_other_device_button'),
              height: height,
              title: t.pages.profiles.fromDevice.button,
              icon: Icons.devices_rounded,
              onTap: () async {
                // the computer listens on the local network only while this dialog is open
                final text = await showDialog<String>(context: context, builder: (_) => const ReceiveLinkDialog());
                if (text == null || !context.mounted) return;
                await ref.read(addProfileNotifierProvider.notifier).addClipboard(text);
              },
            ),
          ],
          const Gap(AddProfileModalConst.fixBtnsGap),
          FixBtn(
            key: const ValueKey('add_manually_button'),
            height: height,
            title: t.common.manually,
            icon: Icons.add,
            onTap: () {
              ref.read(addProfilePageNotifierProvider.notifier).goManual();
            },
          ),
          const Gap(AddProfileModalConst.fixBtnsGap),
        ],
      ),
    );
  }
}
