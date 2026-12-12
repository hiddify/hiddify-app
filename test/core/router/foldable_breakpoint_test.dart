import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/utils/platform_utils.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // An unfolded foldable is a phone in two hands: its inner screen is wider than a tablet's
  // breakpoint, but it should keep the bottom navigation the folded phone has, not a rail.
  Future<Breakpoints> breakpointAt(WidgetTester tester, Size size, {required bool foldable}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    PlatformUtils.isFoldable = foldable;
    addTearDown(() => PlatformUtils.isFoldable = false);

    late Breakpoints active;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            active = Breakpoint(context).activeBreakpoint;
            return const SizedBox();
          },
        ),
      ),
    );
    return active;
  }

  testWidgets('an unfolded foldable keeps the compact layout', (tester) async {
    expect(await breakpointAt(tester, const Size(875, 970), foldable: true), Breakpoints.mobile);
    expect(await breakpointAt(tester, const Size(1000, 740), foldable: true), Breakpoints.mobile);
  });

  testWidgets('a folded foldable in landscape takes the rail like any phone', (tester) async {
    expect(await breakpointAt(tester, const Size(900, 400), foldable: true), Breakpoints.desktop);
  });

  testWidgets('a foldable on an external display keeps the desktop layout', (tester) async {
    // A narrow DeX window is excluded natively, by the display the activity runs on; the
    // width here covers a wide window on the phone's own display.
    expect(await breakpointAt(tester, const Size(1600, 900), foldable: true), Breakpoints.desktop);
  });

  testWidgets('a tablet keeps the rail', (tester) async {
    expect(await breakpointAt(tester, const Size(800, 1280), foldable: false), Breakpoints.tablet);
    expect(await breakpointAt(tester, const Size(1280, 800), foldable: false), Breakpoints.desktop);
  });
}
