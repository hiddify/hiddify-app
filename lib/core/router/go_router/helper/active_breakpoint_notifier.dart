import 'package:hiddify/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'active_breakpoint_notifier.g.dart';

@Riverpod(keepAlive: true)
class ActiveBreakpointNotifier extends _$ActiveBreakpointNotifier {
  @override
  Breakpoints? build() {
    return null;
  }

  void update(Breakpoints breakpoint) {
    if (breakpoint == state) return;
    state = breakpoint;
  }
}

@riverpod
bool? isMobileBreakpoint(Ref ref) {
  final breakpoint = ref.watch(activeBreakpointNotifierProvider);
  if (breakpoint == null) return null;
  return breakpoint == Breakpoints.mobile;
}

class Breakpoint {
  static const sMobile = 0.0;
  static const eMobile = 600.0;
  static const sTable = 601.0;
  static const eTable = 840.0;
  static const sDesktop = 841.0;
  static const eDesktop = double.infinity;

  /// Wider than a tablet: a foldable on an external display (DeX) or a desktop window, where
  /// the extra width is real and the compact layout would only waste it.
  static const foldableMaxWidth = 1200.0;

  Breakpoint(BuildContext context) {
    // rebuilds the caller when the form factor is read again (a window moved to DeX or back)
    context.dependOnInheritedWidgetOfExactType<FormFactorScope>();
    final size = MediaQuery.of(context).size;
    _width = size.width;
    if (PlatformUtils.isFoldable && size.shortestSide >= eMobile && _width < foldableMaxWidth) {
      // An unfolded foldable is a phone in two hands, not a tablet: the bottom navigation
      // stays where the folded phone has it, instead of a rail on the side. Folded, in
      // landscape, it is as short as any phone and takes the rail like one.
      activeBreakpoint = Breakpoints.mobile;
    } else if (_width < eMobile) {
      activeBreakpoint = Breakpoints.mobile;
    } else if (_width < eTable) {
      activeBreakpoint = Breakpoints.tablet;
    } else {
      activeBreakpoint = Breakpoints.desktop;
    }
  }

  late Breakpoints activeBreakpoint;
  late double _width;

  bool isMobile() => activeBreakpoint == Breakpoints.mobile;
  bool isTablet() => activeBreakpoint == Breakpoints.tablet;
  bool isDesktop() => activeBreakpoint == Breakpoints.desktop;

  @override
  String toString() {
    return 'Breakpoint{name: ${activeBreakpoint.name}, width: $_width}';
  }
}

enum Breakpoints { mobile, tablet, desktop }

/// Rebuilds every [Breakpoint] reader below it when [PlatformUtils.foldable] changes.
class FormFactorScope extends InheritedNotifier<ValueNotifier<bool>> {
  FormFactorScope({super.key, required super.child}) : super(notifier: PlatformUtils.foldable);
}
