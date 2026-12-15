import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/qr_image/data/linux_screen_capture.dart';
import 'package:hiddify/features/qr_image/data/screen_capture.dart';

void main() {
  group('captureWithTool, the fallback when the Screenshot portal fails', () {
    test('runs the first tool on PATH and returns the file it wrote', () async {
      final ran = <String>[];
      final result = await LinuxScreenCapture.captureWithTool(
        portalError: 'no portal',
        find: (name) => name == 'scrot' || name == 'import' ? '/usr/bin/$name' : null,
        run: (executable, arguments, _) async {
          ran.add(executable);
          await File(arguments.last).writeAsBytes([1, 2, 3]);
          return 0;
        },
      );
      expect(ran, ['/usr/bin/scrot']);
      expect(result, isA<ScreenCaptured>().having((r) => r.image, 'image', [1, 2, 3]));
    });

    test('a non-zero exit, no file or a timeout is a cancel', () async {
      for (final (exitCode, write) in [(1, true), (0, false), (null, false)]) {
        final result = await LinuxScreenCapture.captureWithTool(
          portalError: 'no portal',
          find: (name) => '/usr/bin/$name',
          run: (executable, arguments, _) async {
            if (write) await File(arguments.last).writeAsBytes([1]);
            return exitCode;
          },
        );
        expect(result, isA<ScreenCaptureCancelled>(), reason: 'exit $exitCode');
      }
    });

    test('a tool that cannot start gives way to the next', () async {
      final result = await LinuxScreenCapture.captureWithTool(
        portalError: 'no portal',
        find: (name) => '/usr/bin/$name',
        run: (executable, arguments, _) async {
          if (executable.endsWith('gnome-screenshot')) throw const ProcessException('gnome-screenshot', []);
          await File(arguments.last).writeAsBytes([7]);
          return 0;
        },
      );
      expect(result, isA<ScreenCaptured>());
    });

    test('without a tool it fails with the portal error', () async {
      final result = await LinuxScreenCapture.captureWithTool(
        portalError: 'no portal',
        find: (_) => null,
        run: (_, _, _) => fail('nothing to run'),
      );
      expect(result, isA<ScreenCaptureFailed>().having((r) => r.reason, 'reason', startsWith('no portal')));
    });
  });
}
