import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/auto_start/model/appimage_auto_start.dart';

/// At login the AppImage file has to start, not the program in its temporary mount (#3122).
void main() {
  String entry(String exec) => '[Desktop Entry]\nType=Application\nName=Hiddify\nExec=$exec\nTerminal=false\n';

  group('appImageExec', () {
    test('quotes a path with spaces', () {
      expect(appImageExec('/home/u/My Apps/Hiddify.AppImage'), '/usr/bin/env "/home/u/My Apps/Hiddify.AppImage"');
    });

    test('escapes for the entry and for Exec, as AppRun does', () {
      expect(appImageExec(r'/a/100%$x"`.AppImage'), r'/usr/bin/env "/a/100%%\\$x\\"\\`.AppImage"');
      expect(appImageExec(r'/a\b'), r'/usr/bin/env "/a\\\\b"');
    });
  });

  group('runningAppImage', () {
    const environment = {'APPIMAGE': '/home/u/Hiddify.AppImage', 'APPDIR': '/tmp/.mount_HiddifX'};

    test('the AppImage the app runs from', () {
      expect(runningAppImage(environment, '/tmp/.mount_HiddifX/hiddify'), '/home/u/Hiddify.AppImage');
      final dir = Directory.systemTemp.createTempSync('hiddify-appdir');
      addTearDown(() => dir.deleteSync(recursive: true));
      final link = Link('${dir.path}/link')..createSync((Directory('${dir.path}/mount')..createSync()).path);
      final mount = Directory(link.path).resolveSymbolicLinksSync();
      expect(runningAppImage({...environment, 'APPDIR': link.path}, '$mount/hiddify'), '/home/u/Hiddify.AppImage');
    });

    test('not the AppImage of another program that started the installed app', () {
      expect(runningAppImage(environment, '/usr/share/hiddify/hiddify'), isNull);
      expect(runningAppImage({'APPIMAGE': '/home/u/Editor.AppImage'}, '/usr/share/hiddify/hiddify'), isNull);
      expect(runningAppImage(const {}, '/usr/share/hiddify/hiddify'), isNull);
    });
  });

  group('isStaleAppImageEntry', () {
    late Directory dir;
    late String executable;
    final exec = appImageExec('/home/u/Hiddify.AppImage');
    bool stale(String current) => isStaleAppImageEntry(entry(current), exec: exec, executable: executable);

    setUp(() {
      dir = Directory.systemTemp.createTempSync('hiddify-auto-start');
      executable = '${dir.path}/mount/hiddify';
      File(executable).createSync(recursive: true);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('the program in a mount, this one or one that is gone', () {
      expect(stale(executable), isTrue);
      expect(stale('/tmp/.mount_HiddifGone/hiddify'), isTrue);
    });

    test('the AppImage at another path', () {
      expect(stale(appImageExec('/home/u/old/Hiddify.AppImage')), isTrue);
    });

    test('the running AppImage, an installed copy and an entry the user changed stay', () {
      final installed = File('${dir.path}/usr/share/hiddify/hiddify')..createSync(recursive: true);
      expect(stale(exec), isFalse);
      expect(stale(installed.path), isFalse);
      expect(stale('/opt/start-vpn.sh --quiet'), isFalse);
      expect(isStaleAppImageEntry('[Desktop Entry]\n', exec: exec, executable: executable), isFalse);
    });
  });
}
