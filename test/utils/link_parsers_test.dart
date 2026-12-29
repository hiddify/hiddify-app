import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/utils/link_parsers.dart';

void main() {
  group("LinkParser.deep - hiddify scheme", () {
    test("path form uses the fragment as the name", () {
      final link = LinkParser.deep("hiddify://import/https://sub.com/x#MyProfile");
      expect(link, isNotNull);
      expect(link!.url, equals("https://sub.com/x"));
      expect(link.name, equals("MyProfile"));
    });

    test("path form without a fragment has an empty name", () {
      final link = LinkParser.deep("hiddify://import/https://sub.com/x");
      expect(link, isNotNull);
      expect(link!.url, equals("https://sub.com/x"));
      expect(link.name, equals(""));
    });

    test("path form keeps the inner query string", () {
      final link = LinkParser.deep("hiddify://import/https://sub.com/x?token=abc#Name");
      expect(link, isNotNull);
      expect(link!.url, equals("https://sub.com/x?token=abc"));
      expect(link.name, equals("Name"));
    });

    test("url-param form falls back to the fragment for the name (#8)", () {
      final link = LinkParser.deep("hiddify://install-config?url=https%3A%2F%2Fsub.com%2Fx#MyProfile");
      expect(link, isNotNull);
      expect(link!.url, equals("https://sub.com/x"));
      expect(link.name, equals("MyProfile"));
    });

    test("url-param form prefers an explicit name= over the fragment", () {
      final link = LinkParser.deep("hiddify://install-config?url=https%3A%2F%2Fsub.com%2Fx&name=Explicit#Fragment");
      expect(link, isNotNull);
      expect(link!.url, equals("https://sub.com/x"));
      expect(link.name, equals("Explicit"));
    });

    test("url-param form with neither name= nor fragment has an empty name", () {
      final link = LinkParser.deep("hiddify://install-config?url=https%3A%2F%2Fsub.com%2Fx");
      expect(link, isNotNull);
      expect(link!.url, equals("https://sub.com/x"));
      expect(link.name, equals(""));
    });
  });

  group("LinkParser.deep - other panel schemes", () {
    test("v2ray with a url param", () {
      final link = LinkParser.deep("v2ray://install?url=https%3A%2F%2Fsub.com%2Fx&name=Sub");
      expect(link, isNotNull);
      expect(link!.url, equals("https://sub.com/x"));
      expect(link.name, equals("Sub"));
    });

    test("v2ray without a url param returns null", () {
      expect(LinkParser.deep("v2ray://install"), isNull);
    });

    test("unknown scheme returns null", () {
      expect(LinkParser.deep("unknown://whatever?url=https%3A%2F%2Fx.com"), isNull);
    });
  });

  group("LinkParser.parse", () {
    test("plain https url is handled by simple()", () {
      final link = LinkParser.parse("https://example.com/sub?name=Foo");
      expect(link, isNotNull);
      expect(link!.url, equals("https://example.com/sub?name=Foo"));
      expect(link.name, equals("Foo"));
    });

    test("hiddify deep link is handled by deep()", () {
      final link = LinkParser.parse("hiddify://install-config?url=https%3A%2F%2Fsub.com%2Fx#Name");
      expect(link, isNotNull);
      expect(link!.url, equals("https://sub.com/x"));
      expect(link.name, equals("Name"));
    });
  });

  // #2720: a host in another script was percent-encoded, which Dart's HTTP client took for an
  // IPv6 address with a zone
  group("LinkParser.parse - a host in another script", () {
    test("plain link gets its host in Punycode", () {
      final link = LinkParser.parse("https://测试.com/sub?name=Foo");
      expect(link!.url, equals("https://xn--0zwm56d.com/sub?name=Foo"));
      expect(link.name, equals("Foo"));
    });

    test("deep link gets its host in Punycode", () {
      final link = LinkParser.parse("hiddify://install-config?url=https%3A%2F%2F%E6%B5%8B%E8%AF%95.com%2Fx#Name");
      expect(link!.url, equals("https://xn--0zwm56d.com/x"));
    });

    test("a Punycode link is kept", () {
      expect(LinkParser.parse("https://xn--0zwm56d.com/sub")!.url, equals("https://xn--0zwm56d.com/sub"));
    });
  });

  // hiddify-app#3156
  group("LinkParser.list", () {
    const a = 'https://a.com/sub/1?token=x';
    const b = 'https://b.com/sub/2';

    test("one link, whatever is around it, with its name", () {
      expect(LinkParser.list('  \n\t $a#Name \u00a0\n\n'), ['$a#Name']);
      expect(LinkParser.list('\u200f\u200b$a\u200e'), [a]);
      expect(LinkParser.list('$a#My name'), ['$a#My name']);
    });

    test("several links, however they are spaced", () {
      expect(LinkParser.list('$a      $b'), [a, b]);
      expect(LinkParser.list('   $a\r\n\r\n      $b\n'), [a, b]);
      expect(LinkParser.list('$a hiddify://import/$b#Name'), [a, 'hiddify://import/$b#Name']);
    });

    test("names with spaces", () {
      expect(LinkParser.list('$a#My name\n$b#نام دوم'), ['$a#My name', '$b#نام دوم']);
      expect(LinkParser.list('$a#My name $b'), ['$a#My name', b]);
    });

    test("a link is there once, whatever its name; the case of its path tells it from another", () {
      expect(LinkParser.list('$a $a#Name\nhttps://A.com/sub/1?token=x hiddify://import/$a'), [a]);
      expect(LinkParser.list('$b/x $b/X'), ['$b/x', '$b/X']);
    });

    test("anything else is no list", () {
      for (final text in [
        '',
        'hello',
        'see $a',
        '$a is a link',
        '$a#Name\nhello',
        '$a\nvless://id@c.com:443#s',
        '$a#x vless://id@c.com:443#s',
        '{"url": "$a"}',
        'proxy-providers:\n  a:\n    url: $a',
        '#profile-title: A\n$a\n$b',
      ]) {
        expect(LinkParser.list(text), isEmpty, reason: text);
      }
    });

    test("a link with another one escaped in it, as a link opened from outside comes, is one link", () {
      final opened = Uri.parse('hiddify://import/$a $b').toString();
      expect(LinkParser.list(opened), [opened]);
    });

    test("a long text is read at once", () {
      final watch = Stopwatch()..start();
      LinkParser.list('$a#n${' ' * 200000}x');
      LinkParser.list('$a#n${' word' * 100000}');
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    });
  });

  group("LinkParser.generateSubShareLink", () {
    test("keeps a non-default port", () {
      expect(
        LinkParser.generateSubShareLink("https://panel.example.com:2053/sub/abc", "Name"),
        equals("https://panel.example.com:2053/sub/abc#Name"),
      );
    });

    test("keeps userinfo, path and query", () {
      expect(
        LinkParser.generateSubShareLink("https://user:pw@example.com/sub/abc?x=1", "Name"),
        equals("https://user:pw@example.com/sub/abc?x=1#Name"),
      );
    });

    test("keeps the original fragment when no name is given", () {
      expect(LinkParser.generateSubShareLink("https://example.com/sub#Old"), equals("https://example.com/sub#Old"));
    });

    test("encodes the name as the fragment", () {
      expect(
        LinkParser.generateSubShareLink("https://example.com/sub", "My Profile"),
        equals("https://example.com/sub#My%20Profile"),
      );
    });
  });
}
