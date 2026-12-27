import 'dart:io';

import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';

Future<void> main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) return;
  final code = input.config.code;
  final android = code.targetOS == OS.android;
  if (!android && code.targetOS != OS.macOS) return;
  final (arch, triple) = switch (code.targetArchitecture) {
    Architecture.arm64 => ('arm64', 'aarch64'),
    Architecture.arm => ('arm', 'armv7a'),
    Architecture.x64 => ('amd64', 'x86_64'),
    Architecture.ia32 => ('386', 'i686'),
    _ => throw UnsupportedError('Firefox VPN: ${code.targetArchitecture}'),
  };
  final root = input.packageRoot.resolve('native/firefox/');
  final library = input.outputDirectory.resolve(android ? 'libfirefox.so' : 'libfirefox.dylib');
  final result = await Process.run(
    'go',
    [
      'build',
      '-mod=readonly',
      '-trimpath',
      '-buildmode=c-shared',
      if (android) '-ldflags=-s -w' else '-ldflags=-s -w -extldflags=-Wl,-headerpad,0x1000',
      '-o',
      library.toFilePath(),
      '.',
    ],
    workingDirectory: root.toFilePath(),
    environment: {
      'GOOS': android ? 'android' : 'darwin',
      'GOARCH': arch,
      'CGO_ENABLED': '1',
      if (android)
        'CC':
            '"${code.cCompiler!.compiler.toFilePath()}" --target=$triple-linux-android${arch == 'arm' ? 'eabi' : ''}${code.android.targetNdkApi}'
      else
        'CC': 'clang -arch ${arch == 'arm64' ? 'arm64' : 'x86_64'}',
    },
  );
  if (result.exitCode != 0) throw StateError('Firefox VPN: ${result.stderr}');
  output.dependencies.addAll(Directory.fromUri(root).listSync().map((file) => file.uri));
  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: 'features/profile/firefox/native.dart',
      linkMode: DynamicLoadingBundled(),
      file: library,
    ),
  );
});
