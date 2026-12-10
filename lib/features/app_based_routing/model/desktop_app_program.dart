import 'dart:convert';

import 'package:drift/drift.dart';

/// The desktop platforms whose apps App-based routing picks by program.
enum DesktopPlatform { windows, macos, linux, ios }

/// How a program is matched when the rule is built: by its file name in any folder, or by its full path.
enum ProgramKind {
  /// A process name, matched in any folder: programs from Hiddify's app list, and ones typed by hand.
  name,

  /// A process path, one folder only: programs picked with Browse.
  path,

  /// iOS, where an app is routed by its sites and IP addresses: one site, a site and its subdomains, sites with a word
  /// in their name, sites matching a pattern, and IP ranges.
  domain,
  domainSuffix,
  domainKeyword,
  domainRegex,
  ipCidr,
}

/// One program of an app. Its kind is fixed when it is added and never changes.
class DesktopAppProgram {
  const DesktopAppProgram(this.value, this.kind);

  /// A file name (`Telegram.exe`) for [ProgramKind.name], a full path for [ProgramKind.path], as found: never
  /// lowercased, so names are sent to the core the way the system shows them.
  final String value;
  final ProgramKind kind;

  Map<String, dynamic> toJson() => {'value': value, 'kind': kind.name};

  factory DesktopAppProgram.fromJson(Map<String, dynamic> json) =>
      DesktopAppProgram(json['value'] as String, ProgramKind.values.byName(json['kind'] as String));

  /// A program that serves its app rather than being it, listed under its own title: a helper (`Code Helper`,
  /// `TelegramWidgetHelper.exe`), a macOS service named by its id (`com.apple.Safari.SandboxBroker`), or anything
  /// in a macOS bundle's Frameworks, XPCServices or LoginItems folder.
  /// A site or an IP range (iOS), not a program.
  bool get isSite => kind.index >= ProgramKind.domain.index;

  bool get isHelper {
    if (isSite) return false;
    final path = value.replaceAll(r'\', '/');
    final name = path.substring(path.lastIndexOf('/') + 1);
    return name.toLowerCase().contains('helper') ||
        (_serviceId.hasMatch(name) && !name.toLowerCase().endsWith('.exe')) ||
        RegExp(r'\.app/Contents/(Frameworks|XPCServices|Library/LoginItems)/').hasMatch(path);
  }

  /// `com.apple.Safari.SandboxBroker`: three or more dotted parts and no file extension a program has.
  static final _serviceId = RegExp(r'^[A-Za-z][\w-]*(\.[A-Za-z][\w-]*){2,}$');

  @override
  bool operator ==(Object other) => other is DesktopAppProgram && other.value == value && other.kind == kind;

  @override
  int get hashCode => Object.hash(value, kind);

  @override
  String toString() => '${kind.name}:$value';
}

/// Programs stored as a JSON list in one text column.
class DesktopAppProgramsConverter extends TypeConverter<List<DesktopAppProgram>, String> {
  const DesktopAppProgramsConverter();

  @override
  List<DesktopAppProgram> fromSql(String fromDb) => [
    for (final item in jsonDecode(fromDb) as List) DesktopAppProgram.fromJson(item as Map<String, dynamic>),
  ];

  @override
  String toSql(List<DesktopAppProgram> value) => jsonEncode([for (final p in value) p.toJson()]);
}

/// A list of strings stored as JSON in one text column.
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) => [for (final item in jsonDecode(fromDb) as List) item as String];

  @override
  String toSql(List<String> value) => jsonEncode(value);
}
