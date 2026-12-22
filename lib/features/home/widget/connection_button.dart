import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:gap/gap.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/preferences/general_preferences.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/dialog/dialog_notifier.dart';
import 'package:hiddify/core/theme/theme_extensions.dart';
import 'package:hiddify/core/widget/ambient_motion.dart';
import 'package:hiddify/core/widget/animated_text.dart';
import 'package:hiddify/core/widget/unique_keys_layout.dart';
import 'package:hiddify/features/chain/model/chain_enum.dart';
import 'package:hiddify/features/chain/overview/chain_mode_icon.dart';
import 'package:hiddify/features/connection/model/connection_failure.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/connection/notifier/connection_notifier.dart';
import 'package:hiddify/features/home/widget/eclipse_button_painter.dart';
import 'package:hiddify/features/home/widget/key_hold.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/proxy/active/active_proxy_notifier.dart';
import 'package:hiddify/features/proxy/model/connection_health.dart';
import 'package:hiddify/features/proxy/model/proxy_entity.dart';
import 'package:hiddify/features/settings/data/config_option_repository.dart';
import 'package:hiddify/features/stats/notifier/stats_notifier.dart';
import 'package:hiddify/gen/assets.gen.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// What the button shows, one value per look.
enum _Look { loading, disconnected, connecting, waiting, noProxies, connected, hotReloading, disconnecting, failed }

/// One look per status the core reports. The core decides when the tunnel is waiting for a ping
/// and when it is connected; the button only shows it.
///
/// The status reloads after every core start; until the new stream answers,
/// the last status holds. A failed start comes back as disconnected with the
/// failure attached.
///
/// A hot reload keeps the tunnel up and has a look of its own.
_Look _lookOf(AsyncValue<ConnectionStatus> status) => switch (status) {
  AsyncError() => _Look.failed,
  AsyncValue(value: Disconnected(connectionFailure: _?)) => _Look.failed,
  AsyncValue(value: Disconnected()) => _Look.disconnected,
  AsyncValue(value: Connecting()) => _Look.connecting,
  AsyncValue(value: Waiting()) => _Look.waiting,
  AsyncValue(value: NoAvailableProxies()) => _Look.noProxies,
  AsyncValue(value: HotReloading()) => _Look.hotReloading,
  AsyncValue(value: Connected()) => _Look.connected,
  AsyncValue(value: Disconnecting()) => _Look.disconnecting,
  _ => _Look.loading,
};

class ConnectionButton extends HookConsumerWidget {
  const ConnectionButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final status = ref.watch(connectionNotifierProvider);
    final look = _held(_lookOf(status));

    // What a tap does follows the core alone, and the core can be stopped whatever it is doing: a
    // tunnel that is up, a start in progress, and a hot reload all turn off at once, and the core
    // cancels what it was busy with.
    final stop = switch (status) {
      AsyncData(value: Connected() || Waiting() || NoAvailableProxies() || Connecting() || HotReloading()) =>
        () => ref.read(connectionNotifierProvider.notifier).toggleConnection(),
      _ => null,
    };
    // With the kill switch on, a tap does not stop the connection: only holding the button until
    // its ring fills does, so a stray tap never sends the traffic out unprotected.
    final killSwitch = ref.watch(ConfigOptions.killSwitchHoldToStop);
    final holdToStop = killSwitch && stop != null;
    final onTap = switch (status) {
      AsyncData(value: Disconnected()) || AsyncError() => () => _connect(ref),
      _ when holdToStop =>
        () => ref.read(inAppNotificationControllerProvider).showInfoToast(t.pages.killSwitch.stopHint),
      _ => stop,
    };

    final failure = switch (status) {
      AsyncError(:final ConnectionFailure error) => error,
      AsyncValue(value: Disconnected(connectionFailure: final failure?)) => failure,
      _ => null,
    };
    // the speeds the button's light follows while connected, and only them: the core's status
    // comes every second and something in it always changed
    final (download, upload) = ref.watch(
      statsNotifierProvider.select((stats) {
        final s = stats.value;
        return s == null ? (0, 0) : (s.downlink.toInt(), s.uplink.toInt());
      }),
    );

    // Connected means some server answers; the user's pick or the chain hop can still be down.
    final health = ref.watch(connectionHealthProvider);
    final h = t.connection.health;
    final chainName = health?.chain?.present(t) ?? '';
    final degraded = look == _Look.connected && (health?.degraded ?? false);
    final hopPending = look == _Look.connected && (health?.hopPending ?? false);

    const buttonTheme = ConnectionButtonTheme.light;
    final today = DateTime.now();
    final button = _ConnectionButton(
      look: look,
      onTap: onTap,
      onHold: holdToStop ? stop : null,
      onErrorDetails: failure == null
          ? null
          : () => ref.read(dialogNotifierProvider.notifier).showCustomAlertFromErr(failure.present(t)),
      errorDetailsLabel: t.connection.errorDetails,
      download: download,
      upload: upload,
      label: switch (look) {
        _Look.loading => "",
        _Look.disconnected => t.connection.tapToConnect,
        _Look.connecting => t.connection.connecting,
        _Look.waiting => t.connection.waiting,
        _Look.noProxies => t.connection.noAvailableProxies,
        // connected says the traffic gets through; when it does not, say what stops it
        _Look.connected when degraded =>
          health!.pick == HealthState.failed ? h.pickDead : h.hopFailed(chain: chainName),
        _Look.connected when hopPending => h.hopPending(chain: chainName),
        _Look.connected => t.connection.connected,
        _Look.hotReloading => t.connection.hotReloading,
        _Look.disconnecting => t.connection.disconnecting,
        _Look.failed => t.connection.failed,
      },
      hint: switch (look) {
        _Look.failed => t.connection.tapToRetry,
        _ when holdToStop => t.pages.killSwitch.holdToStop,
        _ => null,
      },
      searching: hopPending,
      // the chain hop, while the core runs with the chain on
      hop: {_Look.connected, _Look.noProxies, _Look.waiting}.contains(look)
          ? ref.watch(activeProxyCardProvider.select((card) => card?.hopStatus == null ? null : card))
          : null,
      onHop: ref.read(bottomSheetsNotifierProvider.notifier).showConnectionHealth,
      hopLabel: health == null ? '' : '$chainName: ${_hopLabel(h, health)}',
      buttonColor: switch (look) {
        _Look.connected when degraded => _degradedColor,
        // the traffic waits for the chain hop: still on its way
        _Look.connected when hopPending => const Color(0xFF455FE9),
        _Look.connected => buttonTheme.connectedColor!,
        _Look.noProxies => const Color.fromARGB(255, 185, 176, 103),
        _Look.failed => Colors.red,
        // the logo's own blue while the connection is on its way
        _Look.connecting || _Look.waiting || _Look.hotReloading || _Look.disconnecting => const Color(0xFF455FE9),
        _ => buttonTheme.idleColor!,
      },
      image: switch (look) {
        _Look.connected || _Look.noProxies || _Look.hotReloading => Assets.images.connectNorouz,
        _ => Assets.images.disconnectNorouz,
      },
      useImage: today.day >= 19 && today.day <= 23 && today.month == 3,
    );
    return button;
  }

  /// Coming back from the background, the app sets the core up again, and for a moment the status
  /// can read as not connected though the tunnel never went down. So leaving connected for
  /// [_Look.loading] waits [_hold] before it shows, and nothing changes if
  /// connected is back by then.
  ///
  /// Intentional disconnect must not keep the Connected label: it goes through
  /// [_Look.disconnecting], and a bare Connected→Disconnected jump (no Stopping event) must
  /// also clear immediately — holding disconnected made disconnect feel multi-second slow.
  /// A failure is failed, so it still shows at once.
  _Look _held(_Look look) {
    final shown = useRef(look);
    final until = useRef<DateTime?>(null);
    final rebuild = useState(0);
    final steady = {_Look.connected, _Look.noProxies}.contains(shown.value);
    final blip = {_Look.loading}.contains(look);
    var result = look;
    if (steady && blip) {
      until.value ??= DateTime.now().add(_hold);
      if (DateTime.now().isBefore(until.value!)) {
        result = shown.value;
      } else {
        until.value = null;
      }
    } else {
      until.value = null;
    }
    shown.value = result;
    // shows the new look once the hold is over, if nothing else rebuilds the button first
    useEffect(() {
      final end = until.value;
      if (end == null) return null;
      final timer = Timer(end.difference(DateTime.now()), () => rebuild.value++);
      return timer.cancel;
    }, [until.value]);
    return result;
  }

  static const _hold = Duration(milliseconds: 1500);

  /// Connected, but the traffic does not get through: amber, between connected and failed.
  static const _degradedColor = Color(0xFFE3A63A);

  static String _hopLabel(Translations$connection$health$en h, ConnectionHealth health) => switch (health.hopState) {
    HealthState.ok => h.hopReady,
    HealthState.pending => h.hopConnecting,
    HealthState.blocked => h.hopBlocked,
    HealthState.failed => health.hopNoReply ? h.hopNoReply : h.hopBroken,
  };

  /// Connects, or sends the user to add a profile when there is none.
  Future<void> _connect(WidgetRef ref) async {
    final dialogs = ref.read(dialogNotifierProvider.notifier);
    if (ref.read(activeProfileProvider).value == null) {
      await dialogs.showNoActiveProfile();
      ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile();
      return;
    }
    if (await dialogs.showExperimentalFeatureNotice()) {
      await ref.read(connectionNotifierProvider.notifier).toggleConnection();
    }
  }
}

/// The traffic the connect button's light shows while it stands still. Where only reduced motion
/// stills it, it steps with the traffic, so it repaints only when the traffic changes a lot. In the
/// background (a desktop window without focus, a low battery) it shows none and stays as it is: a
/// light that stood still and then jumped with the traffic once a second looked as if the app lagged
/// (#2975).
@visibleForTesting
EclipseTraffic stillLightTraffic(EclipseTraffic t, {required bool background}) => background
    ? const EclipseTraffic()
    : EclipseTraffic(down: (t.down * 4).round() / 4, up: (t.up * 4).round() / 4);

class _ConnectionButton extends HookWidget {
  const _ConnectionButton({
    required this.look,
    required this.onTap,
    required this.onHold,
    required this.onErrorDetails,
    required this.errorDetailsLabel,
    required this.download,
    required this.upload,
    required this.label,
    required this.hint,
    required this.searching,
    required this.hop,
    required this.onHop,
    required this.hopLabel,
    required this.buttonColor,
    required this.image,
    required this.useImage,
  });

  final _Look look;
  final VoidCallback? onTap;

  /// Called once the button has been held until its ring fills; null where holding does nothing.
  /// The kill switch stops the connection this way only.
  final VoidCallback? onHold;

  /// How long the button is held to call [onHold].
  static const _holdFor = Duration(milliseconds: 1500);

  /// Shows what went wrong; null when nothing did.
  final VoidCallback? onErrorDetails;
  final String errorDetailsLabel;

  /// Bytes a second.
  final int download;
  final int upload;
  final String label;
  final String? hint;

  /// Connected, but the traffic still waits for the chain hop: the radar keeps searching.
  final bool searching;

  /// The chain hop as a badge on the button; null with the chain off.
  final ActiveProxyCardData? hop;

  /// Opens the connection check.
  final VoidCallback onHop;

  /// What the badge says to a screen reader and in its tooltip: the chain and its state.
  final String hopLabel;
  final Color buttonColor;
  final AssetGenImage image;
  final bool useImage;

  static const _size = 148.0;

  /// The button is drawn a little smaller than its full design, so it leads the page without
  /// filling it.
  static const _compact = .85;

  /// Room round the button for its light.
  static const _glow = 110.0;

  /// The button and its light take most of a short screen (a TV, a phone held sideways, a small
  /// window): full size from [_fullFrom] logical pixels of height, shrinking evenly to
  /// [_smallest] at [_smallFrom] and below.
  static const _fullFrom = 860.0;
  static const _smallFrom = 640.0;
  static const _smallest = .65;

  /// Seconds after a look begins until its own motion is over: the connected look's spring and
  /// ripple, the error's shake. What follows only drifts. A button that waits for a tap has only
  /// its colour to ease into, and nothing moves in it after.
  static double _settleAfter(EclipseLook look) => look == EclipseLook.idle ? 1 : 3;

  static double _scaleFor(double height) =>
      _smallest + (1 - _smallest) * ((height - _smallFrom) / (_fullFrom - _smallFrom)).clamp(0.0, 1.0);

  EclipseLook get _eclipseLook => switch (look) {
    _Look.loading || _Look.disconnected => EclipseLook.idle,
    _Look.connecting => EclipseLook.starting,
    _Look.disconnecting => EclipseLook.stopping,
    _Look.waiting || _Look.hotReloading => EclipseLook.waiting,
    _Look.connected when searching => EclipseLook.waiting,
    _Look.connected || _Look.noProxies => EclipseLook.connected,
    _Look.failed => EclipseLook.error,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final scale = _compact * _scaleFor(MediaQuery.sizeOf(context).height);
    final clock = useMemoized(() => Stopwatch()..start());
    double now() => clock.elapsedMicroseconds / 1e6;
    // keyboard / TV remote focus: a ring round the button, so the face and its logo stay visible
    final focused = useState(false);
    // how far the hold to stop has come: fills while the button is pressed, drains when let go
    final hold = useAnimationController(duration: _holdFor, reverseDuration: _holdFor ~/ 4);
    final onHoldNow = useRef(onHold)..value = onHold;
    useEffect(() {
      void done(AnimationStatus status) {
        if (status != AnimationStatus.completed) return;
        hold.value = 0;
        onHoldNow.value?.call();
      }

      hold.addStatusListener(done);
      return () => hold.removeStatusListener(done);
    }, [hold]);
    // nothing to hold for any more (the connection went down): the ring empties at once
    useEffect(() {
      if (onHold == null) hold.value = 0;
      return null;
    }, [onHold == null]);

    // when the look last changed, and from what
    final eclipseLook = _eclipseLook;
    final change = useRef((
      look: eclipseLook,
      previous: eclipseLook,
      at: -10.0,
      color: buttonColor,
      previousColor: buttonColor,
    ));
    final previousLook = usePrevious(look);
    // when the button last stopped showing connected
    final leftConnected = useRef(-10.0);
    if (change.value.look != eclipseLook || change.value.color != buttonColor) {
      final last = change.value;
      if (last.look == EclipseLook.connected && eclipseLook != EclipseLook.connected) leftConnected.value = now();
      final eased = Color.lerp(last.previousColor, last.color, ((now() - last.at) / .45).clamp(0.0, 1.0))!;
      // the app opening on a tunnel that is already up, or connected coming back
      // after a moment away, skips the connect animation instead of replaying it
      final skip =
          previousLook == _Look.loading || (eclipseLook == EclipseLook.connected && now() - leftConnected.value < 2);
      change.value = (
        look: eclipseLook,
        previous: last.look,
        at: skip ? now() - 10 : now(),
        color: buttonColor,
        previousColor: eased,
      );
    }

    // the speeds arrive once a second; the light follows them smoothly
    final target = EclipseTraffic(down: EclipseTraffic.level(download), up: EclipseTraffic.level(upload));
    final light = useMemoized(_LightMotion.new);

    // A timer, the AmbientClock's (not useSingleTickerProvider): that hook only allows one createTicker
    // for the State's life, so look/still changes crashed after disconnect→connect.
    // A timer does not stop with its tickers, so it stops itself while the button cannot be
    // seen: under another tab, sheet or route, or with the app not visible. TickerMode says
    // both; App turns it off for the whole app when the app is not visible.
    // both hooks run on every build: `a && b` would skip the second while TickerMode is off and
    // shift every hook after it, so returning to home threw and showed a grey box
    final tickerOn = useValueListenable(TickerMode.getValuesNotifier(context)).enabled;
    // a new look wakes the endless decoration round the button, the chain badge's shine: the chain
    // hop coming up after a long wait changes the look but not the connection. The wake comes
    // after the frame, since it rebuilds everything else that moves
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) => wakeAmbientMotion());
      return null;
    }, [eclipseLook]);
    // The light moves for as long as the endless decoration may run at all, not only for the
    // while it runs after a change: a light that froze where it was, and then jumped with the
    // traffic once a second, looked as if the app had hung.
    final allowed = useValueListenable(ambientMotionAllowed);
    // connecting, searching and disconnecting say the app is busy: they keep moving for as long as
    // they last, also where the endless decoration may not run. A wave that froze half way looked
    // stuck until the core gave up or connected
    final busy = const {EclipseLook.starting, EclipseLook.waiting, EclipseLook.stopping}.contains(eclipseLook);
    final ambient = busy || allowed;
    final ticking = tickerOn && ambient;
    // where the endless motion may not run (the window without focus, a low battery), the light
    // stands still, as it was, and shows no traffic (see stillLightTraffic)
    final still = reduced || !ambient;
    // Once a look has settled, the light and the breathing move slowly enough for 20 fps; the
    // changes between looks keep 30. What a frame costs is mostly the frame itself, the whole
    // window drawn again, so this is a third less of it for as long as the app stays connected.
    // Where the device cannot afford that many frames, the clock steps less often for both.
    final settled = useValueNotifier(false);
    // settled belongs to the look before until the next tick: a new look is never calm, or going
    // from a long wait to connected stopped the clock on the connect motion's first frame
    final calm = useValueListenable(settled) && now() - change.value.at > _settleAfter(eclipseLook);
    final interval = calm ? AmbientClock.decoration : AmbientClock.lively;
    // still, nothing ticks; nor in a button that waits for a tap
    final moving = !still && ticking && !(eclipseLook == EclipseLook.idle && calm);
    // counts the frames asked for: all it says is that the button is to be drawn again
    final frame = useValueNotifier(0);
    useEffect(() {
      if (!moving) return null;
      // on the clock every endless decoration shares, so they all draw in the same frames
      return AmbientClock.subscribe(interval, () {
        final c = change.value;
        settled.value = now() - c.at > _settleAfter(c.look);
        frame.value++;
      });
    }, [moving, interval]);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Semantics(
          button: true,
          enabled: onTap != null,
          onLongPress: onHold,
          label: label,
          hint: hint,
          // drawn at full size, then scaled as a whole (light and badges too) to fit short screens
          child: SizedBox.square(
            dimension: _size * scale,
            child: OverflowBox(
              minWidth: _size,
              maxWidth: _size,
              minHeight: _size,
              maxHeight: _size,
              child: Transform.scale(
                scale: scale,
                child: SizedBox.square(
                  dimension: _size,
                  child: Stack(
                    fit: StackFit.expand,
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: -_glow,
                        top: -_glow,
                        right: -_glow,
                        bottom: -_glow,
                        child: IgnorePointer(
                          child: RepaintBoundary(
                            child: ValueListenableBuilder(
                              valueListenable: frame,
                              builder: (context, _, _) {
                                final c = change.value;
                                // What the frame shows is worked out here, for the moment it is
                                // drawn at, not for the moment the timer asked for it: the two
                                // are up to a screen refresh apart, by a different part of one
                                // each time, and the motion went on unevenly.
                                final at = now();
                                if (moving) {
                                  light.advance(at, target, flowing: c.look != EclipseLook.idle || at - c.at <= 1);
                                } else {
                                  light.pause();
                                }
                                return CustomPaint(
                                  isComplex: true,
                                  // a light that stands still is kept as it was drawn
                                  willChange: moving,
                                  painter: EclipseButtonPainter(
                                    frame: EclipseFrame(
                                      look: c.look,
                                      previous: c.previous,
                                      since: still ? 10 : at - c.at,
                                      time: light.time,
                                      color: c.color,
                                      previousColor: c.previousColor,
                                    ),
                                    radius: _size / 2,
                                    traffic: still ? stillLightTraffic(target, background: !ambient) : light.traffic,
                                    dark: theme.brightness == Brightness.dark,
                                    drawLogo: !useImage,
                                    logoOpacity: look == _Look.loading ? .38 : 1,
                                    pixelRatio: MediaQuery.devicePixelRatioOf(context),
                                    simple: still,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      // the ink only tints the face a little: a solid hover or focus color would hide the logo
                      Listener(
                        onPointerDown: onHold == null ? null : (_) => hold.forward(),
                        onPointerUp: onHold == null ? null : (_) => hold.reverse(),
                        onPointerCancel: onHold == null ? null : (_) => hold.reverse(),
                        // a keyboard's or a TV remote's key holds it as a finger does
                        child: KeyHold(
                          enabled: onHold != null,
                          onHoldStart: hold.forward,
                          onHoldEnd: () {
                            // let go before the ring filled: the tap's hint says to hold on
                            if (hold.value == 0 && !hold.isAnimating) return;
                            hold.reverse();
                            onTap?.call();
                          },
                          onHoldCancel: hold.reverse,
                          child: Material(
                            key: const ValueKey("home_connection_button"),
                            shape: const CircleBorder(),
                            color: Colors.transparent,
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: onTap,
                              // a hold is not also a tap when it is let go
                              onLongPress: onHold == null ? null : () {},
                              onFocusChange: (value) => focused.value = value,
                              focusColor: Colors.transparent,
                              hoverColor: Colors.black.withValues(alpha: .05),
                              highlightColor: Colors.black.withValues(alpha: .06),
                              splashColor: Colors.black.withValues(alpha: .08),
                              child: useImage ? Padding(padding: const EdgeInsets.all(36), child: image.image()) : null,
                            ),
                          ),
                        ),
                      ),
                      // the hold to stop: the face fills from below and a ring closes round it
                      if (onHold != null)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: hold,
                                builder: (context, _) => hold.value == 0
                                    ? const SizedBox.shrink()
                                    : CustomPaint(
                                        painter: _HoldPainter(progress: hold.value, color: theme.colorScheme.error),
                                      ),
                              ),
                            ),
                          ),
                        ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedOpacity(
                            opacity: focused.value ? 1 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: Transform.scale(
                              scale: 1.1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: theme.colorScheme.primary, width: 3),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // the error badge opens what went wrong
                      if (look == _Look.failed && onErrorDetails != null)
                        Positioned.fromRect(
                          rect: EclipseButtonPainter.errorBadgeRect(
                            const Offset(_size / 2, _size / 2),
                            _size / 2,
                          ).inflate(8),
                          child: Semantics(
                            button: true,
                            label: errorDetailsLabel,
                            child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onErrorDetails),
                          ),
                        ),
                      // the chain hop sits on the rim at the top left, half on the button
                      if (hop case final hop?)
                        Positioned.fromRect(
                          rect: Rect.fromCircle(
                            center:
                                const Offset(_size / 2, _size / 2) + Offset.fromDirection(5 * math.pi / 4, _size / 2),
                            radius: _ChainBadge.size / 2,
                          ),
                          child: _ChainBadge(hop, label: hopLabel, onTap: onHop),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Gap(24 * scale),
        Column(
          children: [
            AnimatedText(label, style: theme.textTheme.titleMedium),
            AnimatedSwitcher(
              layoutBuilder: uniqueKeysLayout(),
              duration: const Duration(milliseconds: 250),
              child: hint == null
                  ? const SizedBox.shrink()
                  : Text(
                      hint!,
                      key: ValueKey(hint),
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The hold to stop at [progress], 0 to 1: the face filling from below in [color], and a ring
/// closing round the button clockwise from the top.
class _HoldPainter extends CustomPainter {
  const _HoldPainter({required this.progress, required this.color});
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final face = Rect.fromCircle(center: center, radius: radius);
    canvas
      ..save()
      ..clipPath(Path()..addOval(face))
      ..drawRect(
        Rect.fromLTRB(face.left, face.bottom - face.height * progress, face.right, face.bottom),
        Paint()..color = color.withValues(alpha: .35),
      )
      ..restore()
      ..drawArc(
        Rect.fromCircle(center: center, radius: radius + 8),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_HoldPainter old) => old.progress != progress || old.color != color;
}

/// The light's own clock and the traffic it shows, which go on only while the light moves.
class _LightMotion {
  /// Seconds the light has moved. A light that stops stays as it was, the same rays and flares
  /// where they were, and goes on from there when it moves again; on the wall clock it would jump
  /// to another sky each time.
  double time = 0;

  /// What the light shows of the traffic. The speeds arrive once a second, and it follows them
  /// smoothly.
  EclipseTraffic traffic = const EclipseTraffic();

  /// When it last went on, on the button's clock; null while it stands still.
  double? _last;

  /// Brings both up to [now], following [target]. The clock runs on only while the light is
  /// [flowing].
  void advance(double now, EclipseTraffic target, {required bool flowing}) {
    final passed = now - (_last ?? now);
    _last = now;
    if (passed <= 0) return;
    // the light rises with the traffic in about a second, and fades more slowly, so the stats
    // reloading for a moment (coming back from the background) barely dims it
    double follow(double from, double to) => from + (to - from) * (1 - math.exp(-passed / (to > from ? .8 : 2.5)));
    traffic = EclipseTraffic(down: follow(traffic.down, target.down), up: follow(traffic.up, target.up));
    if (flowing) time += passed;
  }

  /// Stands still from here on, until the next [advance].
  void pause() => _last = null;
}

/// The chain hop on the button: its glyph alone, outlined in the button's face color so it reads
/// on the button and on the page. Filled with a check once up, an outline that breathes while it
/// connects, red with a cross when it fails, grey while it waits for the selected proxy. Opens the
/// connection check.
class _ChainBadge extends StatelessWidget {
  const _ChainBadge(this.card, {required this.label, required this.onTap});
  final ActiveProxyCardData card;
  final String label;
  final VoidCallback onTap;

  static const size = 56.0;

  ChainType get _type => card.chain.isUnblocker() ? ChainType.unblocker : ChainType.extraSecurity;

  IconData get _glyph => switch ((_type, card.hopStatus!)) {
    (ChainType.extraSecurity, StepStatus.connected) => Icons.gpp_good_rounded,
    (ChainType.extraSecurity, StepStatus.failed) => Icons.gpp_bad_rounded,
    (ChainType.extraSecurity, _) => Icons.shield_outlined,
    // a door, not a lock: the unblocker gets the proxy through, it does not secure it. Drawn by
    // PassingDoor; these only tell its running state from its shut one, to switch between them
    (ChainType.unblocker, StepStatus.connected || StepStatus.connecting || StepStatus.slow) =>
      Icons.meeting_room_rounded,
    (ChainType.unblocker, _) => Icons.door_front_door_rounded,
  };

  Widget _glyphWidget(StepStatus status) => switch ((_type, status)) {
    // the traffic keeps getting through on its way and once up, as on the proxy card; still, the
    // door open and the dots lined up, while it waits or fails
    (ChainType.unblocker, _) => PassingDoor(
      size: _glyphSize,
      color: Colors.white,
      animate: status == StepStatus.connecting || status == StepStatus.slow || status == StepStatus.connected,
    ),
    _ => Icon(_glyph, size: _glyphSize, color: Colors.white),
  };

  /// The solid shape under the glyph: the white seal that strokes it and fills its cut-outs. The
  /// door sits on a disc, smaller to stay inside it.
  IconData get _seal => _type == ChainType.extraSecurity ? Icons.shield_rounded : Icons.circle;
  double get _glyphSize => _type == ChainType.extraSecurity ? 40 : 30;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = card.hopStatus!;
    final (main, accent) = _type.colors(card.hopMode);
    // a gradient in the chain's own colors; red when it fails, grey while it waits
    final (from, to) = switch (status) {
      StepStatus.failed => (const Color(0xFFFF6B6B), theme.colorScheme.error),
      StepStatus.waiting => (theme.colorScheme.outline, theme.colorScheme.outlineVariant),
      _ => (main, accent),
    };
    const face = Color(0xFFF7F7F9);
    Widget glyph = SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // the seal: a little larger than the glyph, so it reads as a white stroke, with a soft
          // glow in the state's color
          Icon(
            _seal,
            size: 50,
            color: face,
            shadows: [
              Shadow(color: from.withValues(alpha: status == StepStatus.waiting ? .2 : .55), blurRadius: 14),
              Shadow(color: Colors.black.withValues(alpha: .25), blurRadius: 4, offset: const Offset(0, 2)),
            ],
          ),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (rect) => LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [from, to],
            ).createShader(rect),
            child: _glyphWidget(status),
          ),
        ],
      ),
    );
    // the loops build from a copy: `glyph` itself becomes the result, and a builder that read it
    // would build itself over and over
    final plain = glyph;
    glyph = switch (status) {
      _ when MediaQuery.disableAnimationsOf(context) => plain,
      // the loops below never end: they run on the ambient clock, with the button's light, and stop
      // with it
      // once up, a light sweeps across it now and then
      StepStatus.connected => AmbientLoop(
        period: 3700.ms,
        still: (_) => plain,
        builder: (context, phase) => plain
            .animate(adapter: ValueNotifierAdapter(phase))
            .shimmer(delay: 2500.ms, duration: 1200.ms, color: Colors.white.withValues(alpha: .7)),
      ),
      // on its way: the door opening says so; the shield breathes
      StepStatus.connecting || StepStatus.slow when _type == ChainType.unblocker => plain,
      StepStatus.connecting || StepStatus.slow => AmbientLoop(
        period: 1800.ms,
        still: (_) => plain,
        builder: (context, phase) => ValueListenableBuilder<double>(
          valueListenable: phase,
          // in and out again, 0.9 s each way
          builder: (context, v, child) =>
              Transform.scale(scale: .92 + .12 * Curves.easeInOut.transform(1 - (2 * v - 1).abs()), child: child),
          child: plain,
        ),
      ),
      // failed: one short shake to catch the eye
      StepStatus.failed => plain.animate().shake(hz: 4, rotation: .06, duration: 500.ms),
      StepStatus.waiting => plain,
    };
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          // its shimmer and breathing repaint the badge alone, not the button and the page
          child: RepaintBoundary(
            child: Center(
              child: AnimatedSwitcher(
                layoutBuilder: uniqueKeysLayout(),
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
                child: KeyedSubtree(key: ValueKey(_glyph), child: glyph),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
