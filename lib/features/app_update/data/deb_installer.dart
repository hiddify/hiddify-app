import 'dart:convert';
import 'dart:io';

import 'package:hiddify/features/window/notifier/window_notifier.dart';
import 'package:hiddify/utils/custom_loggers.dart';
import 'package:hiddify/utils/system_program.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

enum DebInstallResult {
  installed,

  /// the user closed the administrator prompt, or gave no right password
  refused,

  /// this system can not ask for the administrator password (no pkexec, or nothing that shows its
  /// prompt), or has no apt-get
  unavailable,
}

typedef ProcessRunner = Future<ProcessResult> Function(String executable, List<String> arguments);

/// Installs a downloaded Debian package of the app with apt-get, as root through pkexec (which the
/// package depends on). Not with the desktop's package app: Ubuntu's App Center takes a package from
/// a file for untrusted and does not install it (hiddify-app#3140).
class DebInstaller with InfraLogger {
  const DebInstaller({this.run = Process.run});

  final ProcessRunner run;

  /// Runs as root with the package and its SHA-256. The package lies in the user's folder, where any
  /// of the user's programs could change it while the password prompt is open: root checks a copy
  /// only it can write, and installs that one.
  ///
  /// apt-get waits for another package manager (the automatic updates) instead of failing at once.
  static const script = r'''
set -e
dir=$(mktemp -d /var/tmp/hiddify-update.XXXXXXXX)
trap 'rm -rf "$dir"' EXIT
cp -- "$1" "$dir/hiddify.deb"
echo "$2  $dir/hiddify.deb" | sha256sum -c --status || { echo "the package changed after it was checked" >&2; exit 1; }
DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=120 install -y "$dir/hiddify.deb"
''';

  /// Returns when apt-get has ended; throws when it did not install the package.
  Future<DebInstallResult> install(File package, String sha256) async {
    final ProcessResult result;
    try {
      result = await run(systemProgram('pkexec') ?? '/usr/bin/pkexec', ['/bin/sh', '-c', script, 'sh', package.path, sha256]);
    } on ProcessException catch (error) {
      loggy.warning('no pkexec to install the update with: $error');
      return DebInstallResult.unavailable;
    }
    if (result.exitCode == 0) return DebInstallResult.installed;
    final errors = result.stderr.toString().trim();
    loggy.warning('the update was not installed (${result.exitCode}): $errors');
    // pkexec: 126 when the prompt was closed; 127 for a wrong password and for everything that kept it
    // from asking or running (the shell's own 127 is a missing apt-get)
    if (result.exitCode == 126) return DebInstallResult.refused;
    if (result.exitCode == 127) {
      return errors.contains('Not authorized') ? DebInstallResult.refused : DebInstallResult.unavailable;
    }
    final lines = const LineSplitter().convert(errors);
    throw Exception(
      lines.where((line) => line.startsWith('E: ')).firstOrNull ?? lines.lastOrNull ?? 'apt-get: ${result.exitCode}',
    );
  }
}

final debInstallerProvider = Provider<DebInstaller>((ref) => const DebInstaller());

/// Quits the app and starts [executable], the updated app, on Linux. The new one starts only once
/// this one has ended: the app has one instance (its GApplication), and one started earlier would
/// only bring this window to the front and end.
final restartIntoProvider = Provider<Future<void> Function(String executable)>(
  (ref) => (executable) async {
    await Process.start('/bin/sh', restartArguments(executable, pid), mode: ProcessStartMode.detached);
    await ref.read(windowNotifierProvider.notifier).exit();
  },
);

/// The arguments of `sh` that start [executable] when the process [pid] has ended, or after 30
/// seconds.
List<String> restartArguments(String executable, int pid) => [
  '-c',
  r'n=0; while kill -0 "$1" 2>/dev/null && [ $n -lt 150 ]; do sleep 0.2; n=$((n+1)); done; exec "$2"',
  'sh',
  '$pid',
  executable,
];
