import 'package:hiddify/features/app_based_routing/model/desktop_app_catalog.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';

/// An app being edited in its sheet, or made with New app. A new app is stored by Add app; an app already in the
/// list keeps each change at once.
class DesktopAppDraft {
  const DesktopAppDraft({
    this.id,
    required this.name,
    required this.origin,
    this.own = const [],
    this.added = const [],
    this.removed = const {},
    this.tags = const [],
    this.picked = false,
    this.ids = const [],
  });

  /// The app as the list shows it; the user's edit is split back into what they added and unticked.
  factory DesktopAppDraft.of(DesktopAppEntry app) => DesktopAppDraft(
    id: app.id,
    name: app.name,
    origin: app.origin,
    own: app.origin == DesktopAppOrigin.custom
        ? const []
        : [
            for (final p in app.programs)
              if (!p.added) p.program,
          ],
    added: [
      for (final p in app.programs)
        if (p.added || app.origin == DesktopAppOrigin.custom) p.program,
    ],
    removed: {
      for (final p in app.programs)
        if (!p.ticked) p.program.value,
    },
    tags: app.tags,
    picked: app.picked,
    ids: app.ids,
  );

  /// A new app of the user's, from the programs Browse or Type a name found.
  factory DesktopAppDraft.custom(String name, List<DesktopAppProgram> programs) =>
      DesktopAppDraft(name: name, origin: DesktopAppOrigin.custom, added: programs, picked: true);

  /// Null for a new app.
  final String? id;
  final String name;
  final DesktopAppOrigin origin;

  /// The programs Hiddify's list or the scan gives the app; none for the user's own apps.
  final List<DesktopAppProgram> own;

  /// The programs the user added: all of a custom app's.
  final List<DesktopAppProgram> added;

  /// Values of the programs the user unticked.
  final Set<String> removed;
  final List<String> tags;

  /// Picked in the list's mode; the boxes show what a pick sends, as the list's opened rows do.
  final bool picked;

  /// Every id a pick of the app may use (an installed app's scan keys), to unpick it whole.
  final List<String> ids;

  bool get isNew => id == null;

  /// Tags are the user's own on their apps and on installed apps the list lacks; the list's apps carry the list's.
  bool get tagsEditable => origin != DesktopAppOrigin.list;

  /// Only the user's own apps can be deleted; the others can be reset to how the list or the scan has them.
  bool get canReset => origin != DesktopAppOrigin.custom && (added.isNotEmpty || removed.isNotEmpty);

  /// Every program, ticked when the app is picked and the user didn't untick it: what a pick sends.
  List<DesktopAppProgramEntry> get programs => [
    for (final p in own) DesktopAppProgramEntry(p, ticked: picked && !removed.contains(p.value)),
    for (final p in added)
      DesktopAppProgramEntry(p, added: origin != DesktopAppOrigin.custom, ticked: picked && !removed.contains(p.value)),
  ];

  /// A new app needs a ticked program; an existing one can always be saved, unpicked too.
  bool get canSave => !isNew || programs.any((p) => p.ticked);

  /// Whether the user may delete [program] from the app: only one they added.
  bool canDelete(DesktopAppProgram program) => added.contains(program);

  DesktopAppDraft copyWith({
    String? name,
    List<DesktopAppProgram>? added,
    Set<String>? removed,
    List<String>? tags,
    bool? picked,
  }) => DesktopAppDraft(
    id: id,
    name: name ?? this.name,
    origin: origin,
    own: own,
    added: added ?? this.added,
    removed: removed ?? this.removed,
    tags: tags ?? this.tags,
    picked: picked ?? this.picked,
    ids: ids,
  );

  /// A program's box, as in the list's opened row: ticking one of an unpicked app picks the app with only that
  /// program; unticking the last ticked one unpicks the app and ticks all its programs again, so picking it
  /// next time picks it whole.
  DesktopAppDraft toggle(String value) {
    final all = [...own, ...added].map((p) => p.value);
    if (!picked) return copyWith(picked: true, removed: {...all}..remove(value));
    if (!removed.contains(value)) {
      final ticked = all.where((v) => !removed.contains(v)).length;
      if (ticked == 1) return copyWith(picked: false, removed: const {});
      return copyWith(removed: {...removed, value});
    }
    return copyWith(removed: {...removed}..remove(value));
  }

  /// Adds [programs] ticked; one the app already has is ticked again instead of added twice.
  DesktopAppDraft add(Iterable<DesktopAppProgram> programs) {
    final known = {...own, ...added};
    return copyWith(
      added: [...added, ...programs.where((p) => !known.contains(p)).toSet()],
      removed: {...removed}..removeAll(programs.map((p) => p.value)),
      // a program added to an unpicked app is wanted: the app is picked
      picked: true,
    );
  }

  DesktopAppDraft delete(DesktopAppProgram program) =>
      copyWith(added: [...added]..remove(program), removed: {...removed}..remove(program.value));

  DesktopAppDraft reset() => copyWith(added: const [], removed: const {});

  DesktopAppDraft toggleTag(String tag) =>
      copyWith(tags: tags.contains(tag) ? ([...tags]..remove(tag)) : [...tags, tag]);
}
