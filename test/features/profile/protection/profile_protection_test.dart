import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/features/profile/model/profile_protection.dart';
import 'package:hiddify/features/profile/protection/stealth_share.dart';

void main() {
  group('protectionOfContent', () {
    test('a fully encrypted config, with comment lines before it', () {
      expect(protectionOfContent('henc://AAAA'), ProfileProtection.full);
      expect(protectionOfContent('hiddify-enc:AAAA'), ProfileProtection.full, reason: 'the legacy prefix');
      expect(protectionOfContent('#profile-title: x\n\nhenc://AAAA\n'), ProfileProtection.full);
    });
    test('a fields-encrypted config', () {
      expect(protectionOfContent('{"_enc":"AQ","outbounds":[{"server":"enc:abc"}]}'), ProfileProtection.fields);
    });
    test('plain content', () {
      expect(protectionOfContent('{"outbounds":[]}'), ProfileProtection.none);
      expect(protectionOfContent('vless://a@b:443#henc://'), ProfileProtection.none);
      expect(protectionOfContent('proxies:\n  - name: henc://x'), ProfileProtection.none);
    });
  });

  test('a subscription link encrypted with the app key is hidden', () {
    expect(isEncryptedLink(' henc://AAAA'), isTrue);
    expect(isEncryptedLink('hiddify-enc:AAAA'), isTrue);
    expect(isEncryptedLink('https://example.com/sub'), isFalse);
    const lock = ProfileLock(linkHidden: true);
    expect(lock.isProtected, isTrue);
    expect(lock.canEdit, isTrue);
    expect(lock.canShareConfig, isFalse);
    expect(const ProfileLock(content: ProfileProtection.full).canEdit, isFalse);
  });

  test('SMS parts: 160 GSM characters, 70 Persian', () {
    expect(smsParts('a' * 160), 1);
    expect(smsParts('a' * 161), 2);
    expect(smsParts('a' * 306), 2);
    expect(smsParts('{' * 80), 1, reason: 'an extension character takes two places');
    expect(smsParts('{' * 81), 2);
    expect(smsParts('س' * 70), 1);
    expect(smsParts('س' * 71), 2);
    expect(smsParts('${'a' * 100}س'), 2, reason: 'one Persian letter makes the whole message UCS-2');
  });
}
