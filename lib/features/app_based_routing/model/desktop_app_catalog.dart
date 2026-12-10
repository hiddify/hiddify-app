import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/app_based_routing/data/desktop_app_scanner.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';
import 'package:hiddify/features/app_based_routing/model/hiddify_app.dart';

/// Where an app in the desktop list comes from.
enum DesktopAppOrigin {
  /// Made by the user.
  custom,

  /// From Hiddify's app list.
  list,

  /// Found installed on this computer, missing from Hiddify's list.
  installed,
}

/// One program of an app as the list shows it.
class DesktopAppProgramEntry {
  const DesktopAppProgramEntry(this.program, {this.added = false, this.ticked = true});

  final DesktopAppProgram program;

  /// Added by the user to an app that isn't theirs.
  final bool added;

  /// Sent to the core when the app is picked; the user can untick one.
  final bool ticked;
}

/// One app of the desktop list, with what the list shows about it.
class DesktopAppEntry {
  const DesktopAppEntry({
    required this.id,
    required this.name,
    required this.origin,
    this.ids = const [],
    this.tags = const [],
    this.programs = const [],
    this.installed = true,
    this.online = false,
    this.edited = false,
    this.picked = false,
    this.listIcon = '',
    this.iconSource,
    this.detail = '',
  });

  /// What picks and edits store: the list id, the custom app's UUID, or the scan's main key.
  final String id;

  /// Every id a pick of this app may use: an installed app's scan keys (the main one can change).
  final List<String> ids;
  final String name;
  final DesktopAppOrigin origin;
  final List<String> tags;
  final List<DesktopAppProgramEntry> programs;
  final bool installed;

  /// One of its programs runs now.
  final bool online;

  /// The user added or unticked programs of an app that isn't theirs.
  final bool edited;
  final bool picked;

  /// Hiddify's list's icon (base64 SVG or PNG), or empty.
  final String listIcon;

  /// What the scanner draws an icon from, for an installed app.
  final String? iconSource;

  /// Shown when the app has no programs on this platform (a macOS bundle id, a Flatpak id).
  final String detail;

  /// The app's box: picked with every program ticked, partly (null) with some unticked, or not picked.
  bool? get checked => !picked
      ? false
      : programs.every((p) => p.ticked)
      ? true
      : null;
}

/// What desktop App-based routing knows about apps here: Hiddify's list, the apps the user made, their edits, and
/// what the scan found installed and running. Picks are kept apart: they are per mode.
class DesktopAppCatalog {
  DesktopAppCatalog({
    required this.platform,
    required this.list,
    this.customApps = const [],
    this.edits = const {},
    this.installed = const [],
    this.running = const {},
  });

  final DesktopPlatform platform;
  final HiddifyAppList list;
  final List<CustomAppEntry> customApps;
  final Map<String, AppEditEntry> edits;
  final List<DesktopApp> installed;

  /// Full paths of the programs running now.
  final Set<String> running;

  /// File names ignore case on Windows and macOS.
  String _norm(String name) => platform == DesktopPlatform.linux ? name : name.toLowerCase();

  static String fileName(String path) => path.substring(path.lastIndexOf(RegExp(r'[\\/]')) + 1);

  /// Where a program is, for showing it: its folder, or for a program inside a macOS app bundle (helpers included),
  /// the bundle (`/Applications/Google Chrome.app`), since the bundle is what the user sees as the app.
  static String locationOf(String path) {
    final i = path.indexOf('.app/');
    return i < 0 ? folderOf(path) : path.substring(0, i + '.app'.length);
  }

  static String folderOf(String path) {
    final i = path.lastIndexOf(RegExp(r'[\\/]'));
    return i <= 0 ? path : path.substring(0, i);
  }

  /// The deepest folder all of [programs]' paths are in, or null when none is a path. Each program then shows only
  /// where it sits inside it.
  static String? baseFolder(Iterable<DesktopAppProgram> programs) {
    final folders = [
      for (final p in programs)
        if (p.kind == ProgramKind.path) locationOf(p.value),
    ];
    if (folders.isEmpty) return null;
    var base = folders.first;
    for (final f in folders.skip(1)) {
      while (base.isNotEmpty &&
          !(f.toLowerCase() == base.toLowerCase() ||
              f.toLowerCase().startsWith('${base.toLowerCase()}\\') ||
              f.startsWith('$base/'))) {
        final i = base.lastIndexOf(RegExp(r'[\\/]'));
        base = i <= 0 ? '' : base.substring(0, i);
      }
    }
    return base.isEmpty ? null : base;
  }

  late final Map<String, CustomAppEntry> _custom = {for (final c in customApps) c.id: c};
  late final Map<String, DesktopApp> _byKey = {
    for (final a in installed)
      for (final k in a.keys) k: a,
  };
  late final Set<String> _runningNames = {for (final p in running) _norm(fileName(p))};
  late final Set<String> _runningPaths = {for (final p in running) _norm(p)};

  /// An installed app's programs: its programs' names, matched in any folder (folders change with updates).
  List<DesktopAppProgram> _scannedPrograms(DesktopApp a) {
    final byName = <String, String>{
      for (final e in a.exePaths) _norm(fileName(e)): fileName(e),
      for (final n in a.matchNames) _norm(n): n,
    };
    final names = byName.values.toList()..sort((x, y) => _norm(x).compareTo(_norm(y)));
    return [for (final n in names) DesktopAppProgram(n, ProgramKind.name)];
  }

  /// The scanned apps each of Hiddify's apps covers, by program name, macOS bundle id or Linux package.
  late final Map<String, List<DesktopApp>> _covers = () {
    final byName = <String, List<DesktopApp>>{};
    for (final a in installed) {
      for (final p in _scannedPrograms(a)) {
        (byName[_norm(p.value)] ??= []).add(a);
      }
    }
    return {
      for (final app in list.apps)
        app.id: {
          for (final n in app.processNames) ...?byName[_norm(n)],
          for (final b in app.bundleIds) ?_byKey['bundle:${b.toLowerCase()}'],
          for (final f in app.flatpakIds) ?_byKey['flatpak:$f'],
          for (final s in app.snapNames) ?_byKey['snap:$s'],
        }.toList(),
    };
  }();

  /// Installed apps Hiddify's list lacks. Programs inside the folder of an app the list covers are that app's helpers
  /// (Claude's chrome-native-host.exe), not an app of their own.
  late final List<DesktopApp> _notInList = () {
    final covered = {for (final apps in _covers.values) ...apps};
    final sep = platform == DesktopPlatform.windows ? r'\' : '/';
    final roots = [
      for (final a in covered)
        for (final r in a.roots) '${_norm(r)}$sep',
    ];
    bool helper(DesktopApp a) => a.exePaths.isNotEmpty && a.exePaths.every((e) => roots.any(_norm(e).startsWith));
    return [
      for (final a in installed)
        if (!covered.contains(a) && !helper(a)) a,
    ];
  }();

  AppEditEntry? _editOf(Iterable<String> ids) {
    for (final id in ids) {
      if (edits[id] case final edit?) return edit;
    }
    return null;
  }

  /// An app's own programs, or null for an id that is nowhere (an app gone from the list, the scan and the
  /// user's apps).
  List<DesktopAppProgram>? _ownPrograms(String id) {
    if (_custom[id] case final c?) return c.programs;
    if (list.byId(id) case final app?) return app.programs;
    if (_byKey[id] case final a?) return _scannedPrograms(a);
    return null;
  }

  /// An app's programs as the user has them: its own plus the ones they added, each ticked unless they unticked it.
  List<DesktopAppProgramEntry> programEntries(String id, [AppEditEntry? edit]) {
    final ids = _byKey[id]?.keys ?? [id];
    edit ??= _editOf(ids);
    final own = _ownPrograms(id) ?? const [];
    final removed = edit?.removed.toSet() ?? const {};
    return [
      for (final p in own) DesktopAppProgramEntry(p, ticked: !removed.contains(p.value)),
      for (final p in edit?.added ?? const <DesktopAppProgram>[])
        if (!own.contains(p)) DesktopAppProgramEntry(p, added: true, ticked: !removed.contains(p.value)),
    ];
  }

  /// The programs a pick of [id] sends to the core.
  List<DesktopAppProgram> programsOf(String id) => [
    for (final e in programEntries(id))
      if (e.ticked) e.program,
  ];

  /// An icon for an app the scan didn't find (one the user made by typing a program's name): its first program
  /// given by path, or one running now under that name; on macOS the app bundle around it.
  String? _programIcon(Iterable<DesktopAppProgramEntry> programs) {
    for (final e in programs) {
      final path = e.program.kind == ProgramKind.path
          ? e.program.value
          : running.where((p) => _norm(fileName(p)) == _norm(e.program.value)).firstOrNull;
      if (path != null) return path.contains('.app/') ? locationOf(path) : path;
    }
    return null;
  }

  bool _runs(Iterable<DesktopAppProgramEntry> programs) => programs.any(
    (e) => e.program.kind == ProgramKind.name
        ? _runningNames.contains(_norm(e.program.value))
        : _runningPaths.contains(_norm(e.program.value)),
  );

  /// Every app of the list: the user's, Hiddify's, and the installed ones Hiddify's list lacks, with [pickedIds]
  /// marked. Not sorted.
  List<DesktopAppEntry> entries(Set<String> pickedIds) {
    DesktopAppEntry entry({
      required String id,
      required List<String> ids,
      required String name,
      required DesktopAppOrigin origin,
      required List<String> tags,
      bool installed = true,
      bool online = false,
      String listIcon = '',
      String? iconSource,
      String detail = '',
    }) {
      final edit = _editOf(ids);
      final programs = programEntries(id, edit);
      return DesktopAppEntry(
        id: id,
        ids: ids,
        name: name,
        origin: origin,
        tags: tags,
        programs: programs,
        installed: installed,
        online: online || _runs(programs),
        edited: origin != DesktopAppOrigin.custom && edit != null && (edit.added.isNotEmpty || edit.removed.isNotEmpty),
        picked: ids.any(pickedIds.contains),
        listIcon: listIcon,
        iconSource: iconSource ?? _programIcon(programs),
        detail: detail,
      );
    }

    bool runs(DesktopApp a) => running.any(a.owns);
    return [
      for (final c in customApps)
        entry(id: c.id, ids: [c.id], name: c.name, origin: DesktopAppOrigin.custom, tags: c.tags),
      for (final app in list.apps)
        entry(
          id: app.id,
          ids: [app.id],
          name: app.name,
          origin: DesktopAppOrigin.list,
          tags: app.tags,
          // iOS can't tell what is installed: every app counts as there
          installed: platform == DesktopPlatform.ios || _covers[app.id]!.isNotEmpty,
          online: _covers[app.id]!.any(runs),
          listIcon: app.icon,
          iconSource: _covers[app.id]!.map((a) => a.iconSource).nonNulls.firstOrNull,
          detail: [...app.bundleIds, ...app.flatpakIds, ...app.snapNames].firstOrNull ?? '',
        ),
      for (final a in _notInList)
        entry(
          id: a.key,
          ids: a.keys,
          name: a.name,
          origin: DesktopAppOrigin.installed,
          tags: _editOf(a.keys)?.tags ?? const [],
          online: runs(a),
          iconSource: a.iconSource,
        ),
    ];
  }
}

/// The list's order: picked apps first, then the rest. In each half: the user's apps, installed apps, then apps not
/// installed; inside each of those, edited apps first, then apps running now, then A to Z.
List<DesktopAppEntry> sortDesktopApps(Iterable<DesktopAppEntry> apps) {
  int group(DesktopAppEntry a) =>
      (a.picked ? 0 : 3) +
      (a.origin == DesktopAppOrigin.custom
          ? 0
          : a.installed
          ? 1
          : 2);
  return apps.toList()..sort((a, b) {
    final g = group(a).compareTo(group(b));
    if (g != 0) return g;
    if (a.edited != b.edited) return a.edited ? -1 : 1;
    if (a.online != b.online) return a.online ? -1 : 1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });
}

/// The tag filter's choice: every app, one tag, or the apps with no tag.
sealed class DesktopAppFilter {
  const DesktopAppFilter();
  bool matches(DesktopAppEntry app);
}

class AllApps extends DesktopAppFilter {
  const AllApps();
  @override
  bool matches(DesktopAppEntry app) => true;
}

class TaggedApps extends DesktopAppFilter {
  const TaggedApps(this.tag);
  final String tag;
  @override
  bool matches(DesktopAppEntry app) => app.tags.contains(tag);
  @override
  bool operator ==(Object other) => other is TaggedApps && other.tag == tag;
  @override
  int get hashCode => tag.hashCode;
}

/// The user's apps and installed apps the list lacks, while they have no tag.
class OtherApps extends DesktopAppFilter {
  const OtherApps();
  @override
  bool matches(DesktopAppEntry app) => app.tags.isEmpty;
}

/// How many apps carry each tag.
Map<String, int> desktopAppTagCounts(Iterable<DesktopAppEntry> apps) {
  final counts = <String, int>{};
  for (final a in apps) {
    for (final t in a.tags) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
  }
  return counts;
}

/// Apps whose name or a program contains [query], ignoring case.
Iterable<DesktopAppEntry> searchDesktopApps(Iterable<DesktopAppEntry> apps, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return apps;
  return apps.where(
    // by name, or by a program's name; never by an iOS app's sites, which name other services (a CDN, telemetry)
    (a) =>
        a.name.toLowerCase().contains(q) ||
        a.programs.any((p) => !p.program.isSite && p.program.value.toLowerCase().contains(q)),
  );
}
