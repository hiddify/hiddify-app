import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/add/widgets/widgets.dart';
import 'package:hiddify/features/profile/notifier/profile_notifier.dart';
import 'package:hiddify/features/screen_qr/notifier/screen_qr_notifier.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The file types a profile can be imported from.
const profileFileExtensions = ['txt', 'json', 'yaml', 'yml', 'conf', 'ovpn', 'zip'];

/// Opens the file picker for a profile file.
///
/// On Android and iOS file_picker turns each extension into a system file type (a MIME type,
/// a UTI) and drops the ones the system has none for, such as conf and ovpn, which grays out
/// WireGuard and OpenVPN files. There the picker shows all files; the import reads the
/// content, not the name.
Future<PlatformFile?> pickProfileFile({TargetPlatform? platform}) {
  final filterByExtension = switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => false,
    _ => true,
  };
  return FilePicker.pickFile(
    type: filterByExtension ? FileType.custom : FileType.any,
    allowedExtensions: filterByExtension ? profileFileExtensions : null,
  );
}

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
            onTap: () async {
              final cr = await Clipboard.getData(Clipboard.kTextPlain).then((value) => value?.text ?? '');
              ref.read(addProfileNotifierProvider.notifier).addClipboard(cr);
            },
          ),
          const Gap(AddProfileModalConst.fixBtnsGap),
          FixBtn(
            key: const ValueKey('add_from_file_button'),
            height: height,
            title: t.common.file,
            icon: Icons.insert_drive_file,
            onTap: () async {
              final picked = await pickProfileFile();
              if (picked == null) return;
              final bytes = await picked.readAsBytes();
              final notifier = ref.read(addProfileNotifierProvider.notifier);
              if (picked.extension?.toLowerCase() == 'zip') {
                notifier.addArchive(bytes, name: picked.name.replaceFirst(RegExp(r'\.zip$', caseSensitive: false), ''));
              } else {
                notifier.addClipboard(decodeTextBytes(bytes));
              }
            },
          ),
          if (canScan) ...[
            const Gap(AddProfileModalConst.fixBtnsGap),
            FixBtn(
              key: const ValueKey('add_by_qr_code_button'),
              height: height,
              // a desktop reads the codes on its screen, a phone with its camera
              title: isDesktop ? t.pages.profiles.fromScreen.button : t.common.qrCode,
              icon: Icons.qr_code_scanner,
              onTap: () async {
                final add = ref.read(addProfileNotifierProvider.notifier);
                if (isDesktop) {
                  for (final code in await ref.read(screenQrNotifierProvider.notifier).scan()) {
                    await add.addClipboard(code);
                  }
                  return;
                }
                final cr = await ref.read(dialogNotifierProvider.notifier).showQrScanner();
                if (cr == null) return;
                add.addClipboard(cr);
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
