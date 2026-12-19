import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/home_widget/home_widget_links.dart';

void main() {
  group('connectionLinkCheck: a connect or disconnect link from any page or app', () {
    test('on Android needs the widget token', () {
      expect(connectionLinkCheck(android: true, ios: false), ConnectionLinkCheck.widgetToken);
    });

    test('on iOS asks the user, since the old widget sends it unchecked', () {
      expect(connectionLinkCheck(android: false, ios: true), ConnectionLinkCheck.askUser);
    });

    test('on desktop does nothing, since no widget sends it there', () {
      expect(connectionLinkCheck(android: false, ios: false), ConnectionLinkCheck.ignore);
    });
  });
}
