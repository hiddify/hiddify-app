import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/home/widget/connection_button.dart';
import 'package:hiddify/features/home/widget/eclipse_button_painter.dart';

void main() {
  test('in the background the still light shows no traffic, so it never jumps with it (#2975)', () {
    const busy = EclipseTraffic(down: .9, up: .4);
    const quiet = EclipseTraffic(down: .1, up: 0);
    expect(stillLightTraffic(busy, background: true), const EclipseTraffic());
    expect(stillLightTraffic(quiet, background: true), stillLightTraffic(busy, background: true));
  });

  test('stilled only by reduced motion, it still steps with the traffic', () {
    expect(stillLightTraffic(const EclipseTraffic(down: .9, up: .4), background: false), const EclipseTraffic(down: 1, up: .5));
    expect(stillLightTraffic(const EclipseTraffic(down: .1, up: 0), background: false), const EclipseTraffic());
  });
}
