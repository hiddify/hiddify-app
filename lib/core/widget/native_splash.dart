import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:hiddify/utils/platform_utils.dart';

const _logo = 'assets/images/logo.svg';
const _light = Color(0xFFFBF8FF);
const _dark = Color(0xFF121318);

/// The native splash, the Hiddify logo on the app's background, from the tap until the app shows its first
/// screen. Removed once: removing it twice fails an assertion.
///
/// Desktop has no native splash: the window is shown during bootstrap, long before the app's first screen,
/// and held frames would leave it blank (white). There Flutter draws the splash itself, from the start, and
/// keeps it over the app ([cover]) until [remove].
abstract final class NativeSplash {
  static bool _removed = false;
  static final _showing = ValueNotifier(true);

  static bool get _drawn => !kIsWeb && PlatformUtils.isDesktop;

  /// Reads and parses the logo into flutter_svg's cache. A logo widget only starts that work when it is
  /// first built, and it ends some frames later; the splash goes after the first frame of the app, so the
  /// logo in the home title was an empty box for a moment (#2800). With the bytes cached it is drawn at
  /// once. Started by [preserve] and awaited, for a limited time, before the app runs.
  static Future<void> precacheLogo() => _logoCached ??= () async {
    // loadBytes itself keeps what it reads in svg.cache, under the key a logo widget asks for
    await SvgAssetLoader(_logo).loadBytes(null);
  }();
  static Future<void>? _logoCached;

  /// Holds Flutter's first frame, so the native splash stays; on desktop, draws the splash.
  static void preserve(WidgetsBinding binding) {
    // errors are reported where bootstrap awaits it
    unawaited(precacheLogo().then((_) {}, onError: (Object _) {}));
    if (kIsWeb) return;
    if (_drawn) {
      runApp(const _Splash());
      return;
    }
    FlutterNativeSplash.preserve(widgetsBinding: binding);
  }

  /// The app, under the splash while it is up (desktop).
  static Widget cover(Widget app) => _drawn ? _SplashCover(child: app) : app;

  /// Lets Flutter's frames through: the splash goes.
  static void remove() {
    if (kIsWeb || _removed) return;
    _removed = true;
    if (_drawn) {
      _showing.value = false;
      return;
    }
    FlutterNativeSplash.remove();
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    final dark = View.of(context).platformDispatcher.platformBrightness == Brightness.dark;
    return ColoredBox(
      color: dark ? _dark : _light,
      child: Center(child: SvgPicture.asset(_logo, width: 96, height: 96)),
    );
  }
}

class _SplashCover extends StatefulWidget {
  const _SplashCover({required this.child});

  final Widget child;

  @override
  State<_SplashCover> createState() => _SplashCoverState();
}

class _SplashCoverState extends State<_SplashCover> {
  /// Out of the tree once faded, so it costs nothing afterwards.
  bool _gone = !NativeSplash._showing.value;

  @override
  Widget build(BuildContext context) {
    if (_gone) return widget.child;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          ValueListenableBuilder(
            valueListenable: NativeSplash._showing,
            builder: (context, showing, splash) => IgnorePointer(
              ignoring: !showing,
              child: AnimatedOpacity(
                opacity: showing ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                onEnd: () => setState(() => _gone = true),
                child: splash,
              ),
            ),
            child: const _Splash(),
          ),
        ],
      ),
    );
  }
}
