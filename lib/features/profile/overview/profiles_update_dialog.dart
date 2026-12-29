import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/model/failures.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/features/profile/notifier/profiles_update_notifier.dart';
import 'package:hiddify/features/profile/notifier/profiles_update_run.dart';
import 'package:hiddify/features/profile/overview/profiles_notifier.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const _success = Color(0xFF32BC32);
const _motion = Duration(milliseconds: 350);

/// Updates every subscription, with its progress in a dialog the user can send to the background.
/// Pressed again while a run is on its way, it only shows that run.
void startProfilesUpdate(WidgetRef ref) {
  final updater = ref.read(foregroundProfilesUpdateNotifierProvider.notifier);
  final run = ref.read(profilesUpdateRunProvider.notifier);
  final dialogs = ref.read(dialogNotifierProvider.notifier);
  if (!run.isRunning) unawaited(updater.trigger());
  unawaited(_open(dialogs, run));
}

/// Shows the run's dialog until the user closes it: then it shrinks to the pill while it runs,
/// and is gone once it ended. The notifiers, not a ref: the widget that opened it may be gone.
Future<void> _open(DialogNotifier dialogs, ProfilesUpdateRunNotifier run) async {
  run.setExpanded(true);
  await dialogs.show<void>(const ProfilesUpdateDialog());
  run.closed();
}

bool _isStale(DateTime? since) => ForegroundProfilesUpdateNotifier.gaveUp(since, DateTime.now());

class ProfilesUpdateDialog extends HookConsumerWidget {
  const ProfilesUpdateDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final strings = t.pages.profiles.updateAll;
    final run = ref.watch(profilesUpdateRunProvider);
    final theme = Theme.of(context);

    // the run was closed elsewhere (its summary dismissed from the pill): nothing left to show
    if (run == null) return const SizedBox.shrink();

    final finished = run.finished;
    final failed = run.failures.length;
    final current = run.current;

    final subtitle = switch (run) {
      ProfilesUpdateRun(items: null) => strings.preparing,
      _ when finished => strings.progress(done: run.done, total: run.total),
      _ => current?.profile.name ?? strings.progress(done: run.done, total: run.total),
    };

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 8),
      content: ConstrainedBox(
        constraints: AlertDialogConst.boxConstraints,
        child: AnimatedSize(
          duration: _motion,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProgressRing(run: run),
              const SizedBox(height: 16),
              _Swap(
                child: Text(
                  finished ? strings.doneTitle : strings.title,
                  key: ValueKey(finished),
                  style: theme.textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 4),
              _Swap(
                child: Text(
                  subtitle,
                  key: ValueKey(subtitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 20),
              Flexible(
                child: _Swap(
                  child: finished
                      ? _Summary(key: const ValueKey('summary'), run: run)
                      : _Steps(key: const ValueKey('steps'), run: run),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (finished)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(failed == 0 ? t.common.done : t.common.close),
          )
        else
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.picture_in_picture_alt_rounded),
            label: Text(strings.background),
          ),
      ],
    );
  }
}

/// A fade with a slight rise between two children with different keys.
class _Swap extends StatelessWidget {
  const _Swap({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: _motion,
    switchInCurve: Curves.easeOutCubic,
    switchOutCurve: Curves.easeInCubic,
    layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, .15), end: Offset.zero).animate(animation),
        child: child,
      ),
    ),
    child: child,
  );
}

/// The share of subscriptions done, as a ring that fills; a badge once the run ended.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.run});

  final ProfilesUpdateRun run;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final failed = run.failures.isNotEmpty;
    final color = !run.finished
        ? scheme.primary
        : failed
        ? scheme.error
        : _success;
    final progress = run.total == 0 ? (run.finished ? 1.0 : null) : run.done / run.total;

    return SizedBox.square(
      dimension: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // a soft glow in the ring's color
          AnimatedContainer(
            duration: _motion,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [color.withValues(alpha: .18), color.withValues(alpha: 0)]),
            ),
          ),
          if (progress == null)
            CircularProgressIndicator(strokeWidth: 6, strokeCap: StrokeCap.round, color: color)
          else
            TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: _motion,
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => SizedBox.expand(
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 6,
                  strokeCap: StrokeCap.round,
                  color: color,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ),
          AnimatedSwitcher(
            duration: _motion,
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
              child: FadeTransition(opacity: animation, child: child),
            ),
            child: run.finished
                ? Icon(
                    failed ? Icons.priority_high_rounded : Icons.check_rounded,
                    key: ValueKey(failed),
                    size: 44,
                    color: color,
                  )
                : Text(
                    run.items == null ? '' : '${run.done}/${run.total}',
                    key: const ValueKey('count'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
          ),
        ],
      ),
    );
  }
}

/// Each subscription with where it is, while the run goes on.
class _Steps extends ConsumerWidget {
  const _Steps({super.key, required this.run});

  final ProfilesUpdateRun run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final items = run.items ?? const [];
    final theme = Theme.of(context);
    return ListView.builder(
      shrinkWrap: true,
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final (status, color) = switch (item.step) {
          ProfileUpdateStep.waiting => (t.pages.profiles.updateAll.waiting, theme.colorScheme.outline),
          ProfileUpdateStep.updating => (t.pages.profiles.updateAll.updating, theme.colorScheme.primary),
          ProfileUpdateStep.updated => (t.pages.profiles.updateAll.updated, _success),
          ProfileUpdateStep.failed => (t.presentShortError(item.error!), theme.colorScheme.error),
        };
        return AnimatedOpacity(
          duration: _motion,
          opacity: item.step == ProfileUpdateStep.waiting ? .55 : 1,
          child: ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: SizedBox.square(
              dimension: 24,
              child: Center(
                child: _StepIcon(step: item.step, color: color),
              ),
            ),
            title: Text(item.profile.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: color),
            ),
          ),
        );
      },
    );
  }
}

class _StepIcon extends StatelessWidget {
  const _StepIcon({required this.step, required this.color});

  final ProfileUpdateStep step;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: _motion,
    transitionBuilder: (child, animation) => ScaleTransition(
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
      child: child,
    ),
    child: switch (step) {
      ProfileUpdateStep.waiting => Icon(Icons.circle_outlined, key: const ValueKey(0), size: 14, color: color),
      ProfileUpdateStep.updating => SizedBox.square(
        key: const ValueKey(1),
        dimension: 18,
        child: CircularProgressIndicator(strokeWidth: 2.5, strokeCap: StrokeCap.round, color: color),
      ),
      ProfileUpdateStep.updated => Icon(Icons.check_circle_rounded, key: const ValueKey(2), size: 22, color: color),
      ProfileUpdateStep.failed => Icon(Icons.error_rounded, key: const ValueKey(3), size: 22, color: color),
    },
  );
}

/// What the run did: how many were updated, could not be (files), or failed; and the subscriptions
/// that are gone or failing for days, to pick and delete here.
class _Summary extends HookConsumerWidget {
  const _Summary({super.key, required this.run});

  final ProfilesUpdateRun run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final strings = t.pages.profiles.updateAll;
    final theme = Theme.of(context);
    final localizations = MaterialLocalizations.of(context);
    final failures = run.failures.toList();
    final gone = run.gone;
    final stale = run.stale(_isStale);
    final deletable = [...gone, ...stale];
    // none is checked: which ones go is the user's to say
    final checked = useState(const <String>{});
    final deleting = useState(false);

    Future<void> delete() async {
      final ids = {...checked.value};
      final confirmed = await ref
          .read(dialogNotifierProvider.notifier)
          .showConfirmation(
            title: strings.stale.delete(count: ids.length),
            message: [
              for (final item in deletable)
                if (ids.contains(item.profile.id)) item.profile.name,
            ].join('\n'),
            icon: Icons.delete_sweep_rounded,
            positiveBtnTxt: t.common.delete,
          );
      if (!confirmed || !context.mounted) return;
      final runNotifier = ref.read(profilesUpdateRunProvider.notifier);
      deleting.value = true;
      // the profiles provider lives only while it is listened to
      final keep = ref.listenManual(profilesNotifierProvider, (_, _) {});
      try {
        await ref.read(profilesNotifierProvider.notifier).deleteProfiles([
          for (final item in deletable)
            if (ids.contains(item.profile.id)) item.profile,
        ]);
      } finally {
        keep.close();
      }
      runNotifier.forget(ids);
      if (context.mounted) deleting.value = false;
    }

    // one reason to delete, and the subscriptions it is about to pick from
    List<Widget> group(IconData icon, String title, String hint, List<ProfileUpdateItem> items) => [
      Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.error)),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(hint, style: theme.textTheme.bodySmall),
      for (final item in items)
        CheckboxListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          value: checked.value.contains(item.profile.id),
          onChanged: deleting.value
              ? null
              : (value) => checked.value = value ?? false
                    ? {...checked.value, item.profile.id}
                    : ({...checked.value}..remove(item.profile.id)),
          title: Text(item.profile.name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            [
              if (item.failingSince case final since? when _isStale(since))
                strings.stale.since(date: localizations.formatMediumDate(since)),
              t.presentShortError(item.error!),
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
    ];

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Stat(count: run.updated, label: strings.stat.updated, icon: Icons.cloud_done_rounded, color: _success),
              const SizedBox(width: 8),
              _Stat(
                count: run.localCount,
                label: strings.stat.files,
                icon: Icons.description_rounded,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(width: 8),
              _Stat(
                count: failures.length,
                label: strings.stat.failed,
                icon: Icons.cloud_off_rounded,
                color: theme.colorScheme.error,
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (run.total == 0)
            _Note(icon: Icons.inbox_rounded, text: strings.none)
          else if (failures.isEmpty)
            _Note(icon: Icons.auto_awesome_rounded, text: strings.allGood, color: _success),
          if (run.localCount > 0)
            _Note(
              icon: Icons.link_off_rounded,
              text: strings.local(count: run.localCount),
            ),
          for (final item in failures)
            if (!deletable.contains(item))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.error_rounded, color: theme.colorScheme.error),
                title: Text(item.profile.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  t.presentShortError(item.error!),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
          if (deletable.isNotEmpty) ...[
            const SizedBox(height: 8),
            // a Material, not a DecoratedBox: the check tiles draw their ink on it
            Material(
              color: theme.colorScheme.errorContainer.withValues(alpha: .35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.colorScheme.error.withValues(alpha: .25)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (gone.isNotEmpty)
                      ...group(Icons.link_off_rounded, strings.gone.title, strings.gone.hint, gone),
                    if (gone.isNotEmpty && stale.isNotEmpty) const SizedBox(height: 12),
                    if (stale.isNotEmpty)
                      ...group(Icons.history_toggle_off_rounded, strings.stale.title, strings.stale.hint, stale),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.error,
                          foregroundColor: theme.colorScheme.onError,
                        ),
                        onPressed: checked.value.isEmpty || deleting.value ? null : delete,
                        icon: deleting.value
                            ? SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.onError),
                              )
                            : const Icon(Icons.delete_sweep_rounded),
                        label: Text(strings.stale.delete(count: checked.value.length)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One count of the summary, counted up from zero.
class _Stat extends StatelessWidget {
  const _Stat({required this.count, required this.label, required this.icon, required this.color});

  final int count;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dim = count == 0;
    return Expanded(
      child: AnimatedOpacity(
        duration: _motion,
        opacity: dim ? .5 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [color.withValues(alpha: .16), color.withValues(alpha: .06)],
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: count.toDouble()),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) => Text(
                  '${value.round()}',
                  style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700, color: color),
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = this.color ?? theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// The run while its dialog is closed: a small pill at the bottom of every page, with its progress.
/// It sits where the app's SnackBars show, not on a page's title for the minutes a run can take.
/// Tapping it opens the dialog again. A run that ended with nothing to look at goes on its own.
class ProfilesUpdatePill extends HookConsumerWidget {
  const ProfilesUpdatePill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(profilesUpdateRunProvider);
    final visible = run != null && !run.expanded;
    final quiet = run != null && run.finished && run.failures.isEmpty;

    useEffect(() {
      if (!visible || !quiet) return null;
      final notifier = ref.read(profilesUpdateRunProvider.notifier);
      final timer = Timer(const Duration(seconds: 5), notifier.dismiss);
      return timer.cancel;
    }, [visible, quiet]);

    // the last run, kept while the pill slides out
    final shown = useRef<ProfilesUpdateRun?>(null);
    if (run != null) shown.value = run;

    // where the app's SnackBars show, above the keyboard too (SnackBarHost lifts them over it).
    // A SnackBar covers it for its few seconds; then it shows again.
    final inset = math.max(MediaQuery.viewPaddingOf(context).bottom, MediaQuery.viewInsetsOf(context).bottom);
    final bottom = inset + snackBarBottomGap(context);
    return Positioned(
      bottom: bottom,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          duration: _motion,
          curve: visible ? Curves.easeOutBack : Curves.easeInCubic,
          offset: visible ? Offset.zero : const Offset(0, 2),
          child: AnimatedOpacity(
            duration: _motion,
            opacity: visible ? 1 : 0,
            child: Center(child: shown.value == null ? const SizedBox.shrink() : _Pill(run: shown.value!)),
          ),
        ),
      ),
    );
  }
}

class _Pill extends ConsumerWidget {
  const _Pill({required this.run});

  final ProfilesUpdateRun run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final strings = t.pages.profiles.updateAll;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final failed = run.failures.length;
    final color = !run.finished
        ? scheme.primary
        : failed > 0
        ? scheme.error
        : _success;

    return Material(
      color: scheme.inverseSurface,
      elevation: 6,
      shadowColor: Colors.black54,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(ref.read(dialogNotifierProvider.notifier), ref.read(profilesUpdateRunProvider.notifier)),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 16, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 20,
                child: run.finished
                    ? Icon(failed > 0 ? Icons.error_rounded : Icons.check_circle_rounded, size: 20, color: color)
                    : TweenAnimationBuilder<double>(
                        tween: Tween(end: run.total == 0 ? 0 : run.done / run.total),
                        duration: _motion,
                        builder: (context, value, _) => CircularProgressIndicator(
                          value: run.items == null ? null : value,
                          strokeWidth: 3,
                          strokeCap: StrokeCap.round,
                          color: scheme.inversePrimary,
                          backgroundColor: scheme.onInverseSurface.withValues(alpha: .2),
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Text(
                run.finished
                    ? [
                        strings.pillDone,
                        '${strings.stat.updated} ${run.updated}',
                        if (failed > 0) '${strings.stat.failed} $failed',
                      ].join(' · ')
                    : strings.pill(done: run.done, total: run.total),
                style: theme.textTheme.labelLarge?.copyWith(color: scheme.onInverseSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
