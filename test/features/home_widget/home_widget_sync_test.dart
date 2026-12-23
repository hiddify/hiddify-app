import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/connection/model/connection_status.dart';
import 'package:hiddify/features/home_widget/home_widget_sync.dart';

void main() {
  // Android redraws the widget as the setting changes: waiting first, a button tapped while the app
  // connected showed nothing for up to 5 s. iOS redraws it only once the tap ends.
  test('a tap while connecting waits on iOS alone', () {
    expect(widgetTapWaits(const Connecting(), iOS: false), isFalse);
    expect(widgetTapWaits(const Connecting(), iOS: true), isTrue);
  });

  test('a tap waits until the app knows whether it is connected', () {
    for (final iOS in [true, false]) {
      expect(widgetTapWaits(null, iOS: iOS), isTrue);
      expect(widgetTapWaits(const Connected(), iOS: iOS), isFalse);
      expect(widgetTapWaits(const Disconnected(), iOS: iOS), isFalse);
    }
  });
}
