import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/qr_image/data/linux_screen_capture.dart';

void main() {
  test('the screenshot the portal saved is read and then removed', () async {
    final dir = await Directory.systemTemp.createTemp('hiddify-qr');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/Screenshot.png');
    await file.writeAsBytes([1, 2, 3]);

    expect(await takeScreenshotFile(file), [1, 2, 3]);
    expect(file.existsSync(), isFalse);
  });

  test('a missing screenshot fails as before, with nothing left to remove', () async {
    final dir = await Directory.systemTemp.createTemp('hiddify-qr');
    addTearDown(() => dir.delete(recursive: true));

    await expectLater(takeScreenshotFile(File('${dir.path}/gone.png')), throwsA(isA<FileSystemException>()));
  });
}
