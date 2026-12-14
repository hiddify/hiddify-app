import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/screen_qr/data/qr_image_decoder.dart';
import 'package:zxing2/qrcode.dart';

/// A PNG of [texts] as QR codes side by side, [scale] pixels a module, on white. Empty: a blank image.
Future<Uint8List> _png(List<String> texts, {int scale = 6}) async {
  final codes = [for (final text in texts) Encoder.encode(text, ErrorCorrectionLevel.m).matrix!];
  const quiet = 4;
  final side = codes.isEmpty ? 30 : [for (final c in codes) c.width].reduce((a, b) => a > b ? a : b) + quiet * 2;
  final width = side * scale * (codes.isEmpty ? 1 : codes.length);
  final height = side * scale;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFFFFFFFF),
    );
  final black = ui.Paint()..color = const ui.Color(0xFF000000);
  for (final (i, code) in codes.indexed) {
    for (var y = 0; y < code.height; y++) {
      for (var x = 0; x < code.width; x++) {
        if (code.get(x, y) != 1) continue;
        final left = (i * side + quiet + x) * scale;
        canvas.drawRect(
          ui.Rect.fromLTWH(left.toDouble(), ((quiet + y) * scale).toDouble(), scale + 0.0, scale + 0.0),
          black,
        );
      }
    }
  }
  final image = await recorder.endRecording().toImage(width, height);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}

void main() {
  const vless = 'vless://00000000-0000-4000-8000-000000000001@example.com:443?security=tls#One';
  const sub = 'https://example.com/sub/two';

  test('reads one code', () async {
    expect(await decodeQrCodes(await _png([vless])), [vless]);
  });

  test('reads every code in the picked area', () async {
    expect(await decodeQrCodes(await _png([vless, sub])), unorderedEquals([vless, sub]));
  });

  test('finds nothing in an image without a code', () async {
    expect(await decodeQrCodes(await _png([])), isEmpty);
  });

  test('throws on bytes that are not an image', () {
    expect(decodeQrCodes(Uint8List.fromList([1, 2, 3])), throwsFormatException);
  });
}
