import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/app_based_routing/model/desktop_app_program.dart';

void main() {
  bool helper(String v, [ProgramKind k = ProgramKind.name]) => DesktopAppProgram(v, k).isHelper;

  test('helpers are told apart from main programs', () {
    expect(helper('Google Chrome Helper (Renderer)'), isTrue);
    expect(helper('TelegramWidgetHelper.exe'), isTrue);
    expect(helper('com.apple.Safari.SandboxBroker'), isTrue);
    expect(
      helper(
        '/Applications/Slack.app/Contents/Frameworks/Slack Login.app/Contents/MacOS/Slack Login',
        ProgramKind.path,
      ),
      isTrue,
    );
    expect(helper('Telegram'), isFalse);
    expect(helper('Telegram.exe'), isFalse);
    expect(helper('Microsoft.Photos.App.exe'), isFalse);
    expect(helper(r'C:\Program Files\Telegram\Telegram.exe', ProgramKind.path), isFalse);
  });
}
