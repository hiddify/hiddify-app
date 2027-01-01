@TestOn('linux')
library;

import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/app_update/data/deb_installer.dart';

void main() {
  late Directory temporary;
  late File package;
  late String digest;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('hiddify-deb-');
    package = File("${temporary.path}/it's a.deb");
    await package.writeAsString('package');
    digest = '${sha256.convert(await package.readAsBytes())}';
  });
  tearDown(() => temporary.delete(recursive: true));

  group('what pkexec answers', () {
    Future<DebInstallResult> answered(int code, [String stderr = '']) =>
        DebInstaller(run: (_, _) async => ProcessResult(1, code, '', stderr)).install(package, digest);

    test('the prompt closed, or a wrong password: refused', () async {
      const error = 'Error executing command as another user:';
      expect(await answered(126, '$error Request dismissed'), DebInstallResult.refused);
      expect(await answered(127, '$error Not authorized\n\nThis incident has been reported.'), DebInstallResult.refused);
    });

    test('no prompt, no apt-get or no pkexec: unavailable', () async {
      expect(
        await answered(127, 'Error executing command as another user: No authentication agent found.'),
        DebInstallResult.unavailable,
      );
      expect(await answered(127, 'sh: 6: apt-get: not found'), DebInstallResult.unavailable);
      final missing = DebInstaller(run: (executable, _) => throw ProcessException(executable, const []));
      expect(await missing.install(package, digest), DebInstallResult.unavailable);
    });

    test('apt-get failed: its error is thrown', () {
      expect(
        answered(100, 'W: a warning\nE: Unmet dependencies.\nE: more'),
        throwsA(isA<Exception>().having((e) => '$e', 'message', contains('E: Unmet dependencies.'))),
      );
    });
  });

  // the script itself, with an apt-get that notes what it got instead of installing
  group('the script', () {
    late File log;
    late DebInstaller installer;

    setUp(() async {
      log = File('${temporary.path}/log');
      final bin = await Directory('${temporary.path}/bin').create();
      final apt = File('${bin.path}/apt-get');
      await apt.writeAsString('''
#!/bin/sh
for last; do :; done
echo "\$DEBIAN_FRONTEND \$*" > '${log.path}'
cat "\$last" >> '${log.path}'
echo "\$last" > '${log.path}.path'
''');
      await Process.run('chmod', ['755', apt.path]);
      installer = DebInstaller(
        run: (executable, arguments) {
          expect(executable, startsWith('/'), reason: 'not one that PATH finds first');
          expect(executable, endsWith('/pkexec'));
          return Process.run(
            arguments.first,
            arguments.sublist(1),
            environment: {'PATH': '${bin.path}:${Platform.environment['PATH']}'},
          );
        },
      );
    });

    test('installs a copy of the package and removes it', () async {
      expect(await installer.install(package, digest), DebInstallResult.installed);
      final lines = await log.readAsLines();
      expect(lines.first, allOf(startsWith('noninteractive '), contains(' install -y /')));
      expect(lines.last, 'package');
      final copy = (await File('${log.path}.path').readAsString()).trim();
      expect(copy, isNot(package.path));
      expect(File(copy).parent.existsSync(), isFalse);
    });

    test('does not install a package that changed after it was checked', () async {
      await package.writeAsString('altered');
      await expectLater(installer.install(package, digest), throwsException);
      expect(log.existsSync(), isFalse);
    });
  });

  test('the updated app starts only after the running one has ended', () async {
    final started = File('${temporary.path}/started');
    final app = File('${temporary.path}/app');
    await app.writeAsString("#!/bin/sh\ntouch '${started.path}'\n");
    await Process.run('chmod', ['755', app.path]);
    final running = await Process.start('sleep', ['60']);
    final waiting = await Process.start('/bin/sh', restartArguments(app.path, running.pid));

    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(started.existsSync(), isFalse);
    running.kill();
    expect(await waiting.exitCode, 0);
    expect(started.existsSync(), isTrue);
  });
}
