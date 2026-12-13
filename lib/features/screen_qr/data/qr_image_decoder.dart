import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:zxing2/qrcode.dart';

/// The most QR codes read from one image.
const _maxCodes = 4;

/// Reads every QR code in an encoded image (PNG, BMP, JPEG…), in the order they were found.
///
/// Flutter decodes the image; the codes are read on another isolate, since a screenshot of a large
/// screen takes a while.
Future<List<String>> decodeQrCodes(Uint8List encodedImage) async {
  final ui.Image image;
  try {
    final codec = await ui.instantiateImageCodec(encodedImage);
    image = (await codec.getNextFrame()).image;
    codec.dispose();
  } catch (e) {
    throw FormatException('not an image this app can read: $e');
  }
  try {
    final rgba = (await image.toByteData())!;
    final (width, height) = (image.width, image.height);
    return await Isolate.run(() => _decode(rgba.buffer.asInt32List(), width, height));
  } finally {
    image.dispose();
  }
}

/// [pixels] are RGBA (toByteData's default), one int each. zxing2 takes ARGB, but red and blue weigh the same in the
/// brightness it computes, so they can stay swapped.
List<String> _decode(Int32List pixels, int width, int height) {
  final found = <String>[];
  // zxing2 reads one code at a time: blank each code found and look again
  while (found.length < _maxCodes) {
    final result = _readOne(pixels, width, height);
    // the same code again: blanking it didn't work, so there is nothing more to find
    if (result == null || found.contains(result.text)) break;
    found.add(result.text);
    final points = result.resultPoints;
    if (points.isEmpty) break;
    _blank(pixels, width, height, points);
  }
  return found;
}

Result? _readOne(Int32List pixels, int width, int height) {
  final source = RGBLuminanceSource(width, height, pixels);
  for (final binarizer in <Binarizer Function(LuminanceSource)>[HybridBinarizer.new, GlobalHistogramBinarizer.new]) {
    try {
      return QRCodeReader().decode(BinaryBitmap(binarizer(source)));
    } on ReaderException {
      // try the next binarizer
    }
  }
  return null;
}

/// Paints white over the code. Its points are the centers of the finder squares, 3.5 modules in from
/// its edges: a margin of a quarter of their span reaches the edges, but not a code next to it.
void _blank(Int32List pixels, int width, int height, List<ResultPoint?> points) {
  final xs = [for (final p in points.nonNulls) p.x];
  final ys = [for (final p in points.nonNulls) p.y];
  if (xs.isEmpty) return;
  final minX = xs.reduce(min);
  final maxX = xs.reduce(max);
  final minY = ys.reduce(min);
  final maxY = ys.reduce(max);
  final margin = max(maxX - minX, maxY - minY) / 4;
  final left = (minX - margin).floor().clamp(0, width - 1);
  final right = (maxX + margin).ceil().clamp(0, width - 1);
  final top = (minY - margin).floor().clamp(0, height - 1);
  final bottom = (maxY + margin).ceil().clamp(0, height - 1);
  for (var y = top; y <= bottom; y++) {
    pixels.fillRange(y * width + left, y * width + right + 1, 0xFFFFFFFF);
  }
}
