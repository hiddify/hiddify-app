import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:hiddify/features/qr_image/data/screen_capture.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:win32/win32.dart' as win32;

/// Windows: the Snipping Tool overlay (`ms-screenclip:`). It puts the snip on the clipboard and
/// tells nobody, so the snip is found by watching the clipboard. Its process stays alive after a
/// cancel, so a cancel is found when the overlay stops being the foreground window.
class WindowsScreenCapture extends ScreenCapture {
  const WindowsScreenCapture();

  static const _overlayExes = ['snippingtool.exe', 'screenclippinghost.exe'];
  static const _poll = Duration(milliseconds: 150);
  static const _cancelGrace = Duration(milliseconds: 1500);
  static const _timeout = Duration(minutes: 2);

  @override
  Future<ScreenCaptureResult> capture() async {
    final startSeq = win32.GetClipboardSequenceNumber();
    if (!await launchUrl(Uri.parse('ms-screenclip:'))) {
      return const ScreenCaptureFailed('could not open the Snipping Tool (ms-screenclip:)');
    }
    final started = DateTime.now();
    int? overlayPid;
    DateTime? overlayLeftAt;
    while (DateTime.now().difference(started) < _timeout) {
      await Future<void>.delayed(_poll);
      if (win32.GetClipboardSequenceNumber() != startSeq && win32.IsClipboardFormatAvailable(win32.CF_DIB).value) {
        final bmp = _readClipboardBmp();
        if (bmp != null) return ScreenCaptured(bmp);
      }
      final fgPid = _foregroundPid();
      if (overlayPid == null) {
        if (fgPid != null && _overlayExes.contains(_exeName(fgPid))) overlayPid = fgPid;
        // the overlay never came up
        if (overlayPid == null && DateTime.now().difference(started) > const Duration(seconds: 10)) {
          return const ScreenCaptureFailed('the Snipping Tool overlay did not come to the front');
        }
        continue;
      }
      if (fgPid == overlayPid) {
        overlayLeftAt = null;
        continue;
      }
      overlayLeftAt ??= DateTime.now();
      if (DateTime.now().difference(overlayLeftAt) > _cancelGrace) {
        return const ScreenCaptureCancelled();
      }
    }
    return const ScreenCaptureCancelled();
  }

  @override
  Future<Uint8List?> clipboardImage() async =>
      win32.IsClipboardFormatAvailable(win32.CF_DIB).value ? _readClipboardBmp() : null;

  int? _foregroundPid() => using((arena) {
    final pid = arena<Uint32>();
    final window = win32.GetForegroundWindow();
    if (window.address == 0) return null;
    win32.GetWindowThreadProcessId(window, pid);
    return pid.value == 0 ? null : pid.value;
  });

  String? _exeName(int pid) {
    final process = win32.OpenProcess(win32.PROCESS_QUERY_LIMITED_INFORMATION, false, pid).value;
    if (process.address == 0) return null;
    try {
      return using((arena) {
        final size = arena<Uint32>()..value = 1024;
        final buffer = win32.wsalloc(1024, arena);
        if (!win32.QueryFullProcessImageName(process, win32.PROCESS_NAME_WIN32, buffer, size).value) return null;
        final path = buffer.toDartString();
        return path.substring(path.lastIndexOf('\\') + 1).toLowerCase();
      });
    } finally {
      win32.CloseHandle(process);
    }
  }

  /// The clipboard's device-independent bitmap, made a BMP file by adding the 14-byte file header.
  Uint8List? _readClipboardBmp() {
    if (!win32.OpenClipboard(null).value) return null;
    try {
      final handle = win32.GetClipboardData(win32.CF_DIB).value;
      if (handle.address == 0) return null;
      final memory = win32.HGLOBAL(handle);
      final size = win32.GlobalSize(memory).value;
      final data = win32.GlobalLock(memory).value;
      if (data.address == 0) return null;
      try {
        if (size < 40) return null;
        final dib = Uint8List.fromList(data.cast<Uint8>().asTypedList(size));
        final header = ByteData.sublistView(dib);
        final headerSize = header.getUint32(0, Endian.little);
        final bitCount = header.getUint16(14, Endian.little);
        final compression = header.getUint32(16, Endian.little);
        final colorsUsed = header.getUint32(32, Endian.little);
        const biBitfields = 3;
        const biAlphaBitfields = 6;
        final masks = headerSize == 40 ? (compression == biBitfields ? 12 : (compression == biAlphaBitfields ? 16 : 0)) : 0;
        final colors = colorsUsed != 0 ? colorsUsed : (bitCount <= 8 ? 1 << bitCount : 0);
        final pixelOffset = 14 + headerSize + masks + colors * 4;
        final file = ByteData(14)
          ..setUint8(0, 0x42) // B
          ..setUint8(1, 0x4D) // M
          ..setUint32(2, 14 + dib.length, Endian.little)
          ..setUint32(10, pixelOffset, Endian.little);
        return Uint8List.fromList([...file.buffer.asUint8List(), ...dib]);
      } finally {
        win32.GlobalUnlock(memory);
      }
    } finally {
      win32.CloseClipboard();
    }
  }
}
