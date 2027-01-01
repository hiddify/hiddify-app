import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/router/deep_linking/url_protocol/protocol.dart';

void main() {
  // #3211: C:\Program.exe was started instead, where there is one
  test('the command of a link handler quotes a path with a space', () {
    expect(
      ProtocolHandler.command(r'C:\Program Files\Hiddify\Hiddify.exe', ['%s']),
      r'"C:\Program Files\Hiddify\Hiddify.exe" "%1"',
    );
    expect(ProtocolHandler.command(r'C:\a.exe', ['--x="y"', '%s']), r'"C:\a.exe" "--x=\"y\"" "%1"');
  });
}
