import 'dart:io';

/// The folders of programs only an administrator can change; NixOS has its setuid programs (pkexec, sudo) and the
/// rest in its own.
const _systemFolders = [
  '/run/wrappers/bin',
  '/usr/bin',
  '/bin',
  '/usr/sbin',
  '/sbin',
  '/usr/local/bin',
  '/run/current-system/sw/bin',
];

/// The full path of [program], one that asks for the administrator's password or runs with their rights; null when
/// the system does not have it. PATH is not searched: it often starts with a folder of the user (`~/.local/bin`),
/// where any of their programs can put one of the same name (#3211). A full path is only checked.
String? systemProgram(String program, {List<String> folders = _systemFolders}) {
  if (program.startsWith('/')) return File(program).existsSync() ? program : null;
  return folders.map((folder) => '$folder/$program').where((path) => File(path).existsSync()).firstOrNull;
}
