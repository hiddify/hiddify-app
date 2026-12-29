import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/add/widgets/fix_btns.dart';

// hiddify-app#3156
void main() {
  const a = 'https://a.com/sub/1?token=x';
  const b = 'https://b.com/sub/2';

  test('one link, whatever is around it, with its name', () {
    expect(pastedContent('  \n\t $a#Name \u00a0\n\n'), '$a#Name');
    expect(pastedContent('\u200f\u200b$a\u200e'), a);
  });

  test('several links become one content, one link a line, each once', () {
    expect(pastedContent('$a      $b'), '$a\n$b');
    expect(pastedContent('   $a\r\n\r\n      $b\n$a'), '$a\n$b');
    expect(pastedContent('$a hiddify://import/$b#Name'), '$a\n$b');
  });

  test('anything else is left as it is', () {
    for (final text in [
      'hello',
      'https://a.com/sub#My name',
      '$a\nvless://id@c.com:443#s',
      ' vless://id@c.com:443#s\nvless://id@d.com:443#s',
      'http://a.com:8080\nhttp://b.com:8080',
      '{"url": "$a"}',
    ]) {
      expect(pastedContent(text), text);
    }
  });
}
