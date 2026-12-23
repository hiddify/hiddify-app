import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/model/environment.dart';
import 'package:hiddify/features/app_update/data/github_release_parser.dart';
import 'package:hiddify/features/app_update/model/install_kind.dart';
import 'package:hiddify/features/app_update/model/release_order.dart';
import 'package:hiddify/features/app_update/model/remote_version_entity.dart';

Map<String, dynamic> _release(
  String tag, {
  bool draft = false,
  bool prerelease = false,
  List<String> assets = const [],
  String? body,
}) => {
  'tag_name': tag,
  'body': ?body,
  'draft': draft,
  'prerelease': prerelease,
  'html_url': 'https://github.com/hiddify/hiddify-app/releases/tag/$tag',
  'published_at': '2026-11-01T22:42:47Z',
  'assets': [
    for (final name in assets)
      {
        'name': name,
        'browser_download_url': 'https://github.com/hiddify/hiddify-app/releases/download/$tag/$name',
        'size': 42,
      },
  ],
};

void main() {
  group('a release tag', () {
    test('names its version', () {
      final release = GithubReleaseParser.parse(_release('v5.4.0', assets: ['Hiddify-MacOS.dmg']))!;
      expect(release.version, '5.4.0');
      expect(release.preRelease, isFalse);
      expect(release.flavor, Environment.prod);
      expect(release.asset('Hiddify-MacOS.dmg')!.size, 42);
    });

    test('still a pre-release on GitHub is one, whatever its tag', () {
      expect(GithubReleaseParser.parse(_release('v5.9.2', prerelease: true))!.preRelease, isTrue);
    });

    test('with a suffix is a pre-release, .dev a dev build', () {
      expect(GithubReleaseParser.parse(_release('v5.5.0-beta.1'))!.preRelease, isTrue);
      final dev = GithubReleaseParser.parse(_release('v5.5.0.dev'))!;
      expect(dev.flavor, Environment.dev);
      expect(dev.version, '5.5.0');
      expect(GithubReleaseParser.parse(_release('v5.4.0+540'))!.buildNumber, '540');
    });

    test('.bN is a beta of the version, older than its release', () {
      final beta = GithubReleaseParser.parse(_release('v6.3.0.b1'))!;
      expect((beta.version, beta.suffix, beta.preRelease), ('6.3.0', 'b1', true));
      expect(beta.presentVersion, '6.3.0.b1');

      final order = [('6.2.9', ''), ('6.3.0', 'b1'), ('6.3.0', 'b2'), ('6.3.0', 'b10'), ('6.3.0', ''), ('6.3.1', 'b1')];
      for (var i = 1; i < order.length; i++) {
        final (older, newer) = (order[i - 1], order[i]);
        expect(releaseOrder(newer.$1, newer.$2) > releaseOrder(older.$1, older.$2), isTrue, reason: '$newer > $older');
      }
    });

    test('that is no version, or a draft, is no release', () {
      expect(GithubReleaseParser.parse(_release('draft')), isNull);
      expect(GithubReleaseParser.parse(_release('v5.4.0', draft: true)), isNull);
    });
  });

  group('the change log of a release', () {
    const table = '## Downloads\n\n<!-- ASSETS:BEGIN -->\n<table>\n<tr><td>x</td></tr>\n</table>\n<!-- ASSETS:END -->';

    test('is the Change Logs section, without the rest of the notes', () {
      final release = GithubReleaseParser.parse(
        _release(
          'v5.6.0',
          body:
              '# Change Logs\n\n- **WARP** connects faster\n<!-- note -->\n- fixed a crash\n\n'
              '### Android\n- TV\n\n'
              '# Download\n\n$table\n\n**List of all changes:** [ChangeLog](https://x)',
        ),
      )!;
      expect(release.changelog, '- **WARP** connects faster\n\n- fixed a crash\n\n### Android\n- TV');
    });

    test('ends at a rule or the download table', () {
      expect(GithubReleaseParser.changelog('## Changelog\r\n- a\r\n---\nmore'), '- a');
      expect(GithubReleaseParser.changelog("## What's new:\n- b\n$table"), '- b');
      expect(
        GithubReleaseParser.changelog('# Change Logs\n- c\n### iOS\n- d\n## Downloads\n**Download**'),
        '- c\n### iOS\n- d',
      );
    });

    test('is null when the notes have none or it is empty', () {
      expect(GithubReleaseParser.parse(_release('v5.6.0'))!.changelog, isNull);
      expect(GithubReleaseParser.changelog('**Download**\n\n$table'), isNull);
      expect(GithubReleaseParser.changelog('# Change Logs\n\n<!-- none -->\n# Downloads\n$table'), isNull);
    });

    test('a long one is cut at a line', () {
      final long = GithubReleaseParser.changelog('# Change Logs\n${List.filled(500, '- a change').join('\n')}')!;
      expect(long.length, lessThan(GithubReleaseParser.maxChangelogLength + 10));
      expect(long, endsWith('- a change\n\n…'));
    });
  });

  group('the file an install updates from', () {
    final release = GithubReleaseParser.parse(
      _release(
        'v5.4.0',
        assets: [
          'Hiddify-Android-arm64.apk',
          'Hiddify-Android-arm7.apk',
          'Hiddify-Android-x86_64.apk',
          'Hiddify-Android-universal.apk',
          'Hiddify-Windows-Setup-x64.exe',
          'Hiddify-Windows-Setup-x64.Msix',
          'Hiddify-Windows-Portable-x64.zip',
          'Hiddify-Linux-x64.AppImage',
          'Hiddify-Debian-x64.deb',
          'Hiddify-MacOS.dmg',
          'Hiddify-MacOS-AppStore.dmg',
        ],
      ),
    )!;
    String? asset(InstallKind kind, {List<String> abis = const []}) => kind.assetIn(release, abis: abis)?.name;

    test('an APK is the one of the device ABI, else the universal one', () {
      expect(asset(InstallKind.androidApk, abis: ['arm64-v8a', 'armeabi-v7a']), 'Hiddify-Android-arm64.apk');
      expect(asset(InstallKind.androidApk, abis: ['armeabi-v7a']), 'Hiddify-Android-arm7.apk');
      expect(asset(InstallKind.androidApk, abis: ['x86_64']), 'Hiddify-Android-x86_64.apk');
      expect(asset(InstallKind.androidApk, abis: ['riscv64']), 'Hiddify-Android-universal.apk');
      expect(asset(InstallKind.androidApk), 'Hiddify-Android-universal.apk');
    });

    test('each desktop install takes its own format, never a store build', () {
      expect(asset(InstallKind.windowsSetup), 'Hiddify-Windows-Setup-x64.exe');
      expect(asset(InstallKind.linuxAppImage), 'Hiddify-Linux-x64.AppImage');
      expect(asset(InstallKind.linuxDeb), 'Hiddify-Debian-x64.deb');
      expect(asset(InstallKind.macOS), 'Hiddify-MacOS.dmg');
    });

    test('on an arm64 Linux the update is the arm64 build, never the x64 one', () {
      final withArm = GithubReleaseParser.parse(
        _release(
          'v5.6.0',
          assets: [
            'Hiddify-Linux-x64.AppImage',
            'Hiddify-Debian-x64.deb',
            'Hiddify-Linux-arm64.AppImage',
            'Hiddify-Debian-arm64.deb',
          ],
        ),
      )!;
      String? arm(InstallKind kind, RemoteVersionEntity r) => kind.assetIn(r, arm64: true)?.name;
      expect(arm(InstallKind.linuxAppImage, withArm), 'Hiddify-Linux-arm64.AppImage');
      expect(arm(InstallKind.linuxDeb, withArm), 'Hiddify-Debian-arm64.deb');
      // a release without arm64 Linux files opens the release page instead of installing x64
      expect(arm(InstallKind.linuxAppImage, release), isNull);
      expect(arm(InstallKind.linuxDeb, release), isNull);
    });

    test('a store install, the portable zip and other Linux installs download nothing', () {
      for (final kind in [InstallKind.store, InstallKind.windowsPortable, InstallKind.linuxOther]) {
        expect(asset(kind), isNull, reason: '$kind');
        expect(kind.installsItself, isFalse, reason: '$kind');
      }
    });

    test('a release without the file downloads nothing', () {
      final bare = GithubReleaseParser.parse(_release('v5.4.0'))!;
      expect(InstallKind.windowsSetup.assetIn(bare), isNull);
    });
  });

  test('a store release never updates itself', () {
    for (final release in [Release.googlePlay, Release.appStore, Release.microsoftStore]) {
      expect(release.allowCustomUpdateChecker, isFalse, reason: '$release');
      expect(InstallKind.detect(release), InstallKind.store, reason: '$release');
    }
    expect(Release.general.allowCustomUpdateChecker, isTrue);
  });

  test('an MSIX package runs from WindowsApps', () {
    expect(Release.isMsix(r'C:\Program Files\WindowsApps\Hiddify_5.4.0.0_x64__abc\hiddify.exe'), isTrue);
    expect(Release.isMsix(r'C:\Program Files\Hiddify\Hiddify.exe'), isFalse);
  });
}
