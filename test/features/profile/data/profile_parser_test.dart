import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:hiddify/core/db/db.dart';
import 'package:hiddify/features/profile/data/profile_data_mapper.dart';
import 'package:hiddify/features/profile/data/profile_parser.dart';
import 'package:hiddify/features/profile/model/profile_entity.dart';
import 'package:hiddify/features/profile/model/profile_failure.dart';
import 'package:hiddify/singbox/model/singbox_config_enum.dart';
import 'package:uuid/uuid.dart';

/// Runs the real download → populate → parse flow for a remote profile from a
/// map of raw single-value response headers.
Either<ProfileFailure, ProfileEntity> parseRemoteWithHeaders(
  Map<String, String> rawHeaders, {
  String url = "https://example.com/",
  UserOverride? userOverride,
}) {
  return ProfileParser.populateHeaders(content: '', remoteHeaders: rawHeaders).flatMap(
    (headers) => ProfileParser.parse(
      tempFilePath: '',
      profile: ProfileEntity.remote(
        id: const Uuid().v4(),
        active: true,
        name: '',
        url: url,
        lastUpdate: DateTime.now(),
        userOverride: userOverride,
        populatedHeaders: headers,
      ),
    ),
  );
}

/// Assert [either] is a parsed remote profile and hand it to [check].
void expectRemote(Either<ProfileFailure, ProfileEntity> either, void Function(RemoteProfileEntity rp) check) {
  expect(either.isRight(), true);
  either.match((l) => fail('parse failed: $l'), (r) {
    expect(r is RemoteProfileEntity, true);
    check(r as RemoteProfileEntity);
  });
}

/// Build and decode the profile-override JSON from raw headers / user override.
Map<String, dynamic> decodeOverride({Map<String, dynamic>? headers, UserOverride? userOverride}) {
  return jsonDecode(ProfileParser.profileOverride(populatedHeaders: headers, userOverride: userOverride))
      as Map<String, dynamic>;
}

void main() {
  const validBaseUrl = "https://example.com/configurations/user1/filename.yaml";
  const validExtendedUrl = "https://example.com/configurations/user1/filename.yaml?test#b";
  const validSupportUrl = "https://example.com/support";
  const validIpinfoUrl = "https://example.com/ipapi/json";

  group("parse", () {
    test("Should use filename in url with no headers and fragment", () {
      final profile = ProfileParser.parse(
        tempFilePath: '',
        profile: ProfileEntity.remote(
          id: const Uuid().v4(),
          active: true,
          name: '',
          url: validBaseUrl,
          lastUpdate: DateTime.now(),
        ),
      );
      expect(profile.isRight(), true);
      profile.match((l) {}, (r) {
        expect(r is RemoteProfileEntity, true);
        r.map(
          remote: (rp) {
            expect(rp.name, equals("filename"));
            expect(rp.url, equals(validBaseUrl));
            expect(rp.options, isNull);
            expect(rp.subInfo, isNull);
          },
          local: (lp) {},
        );
      });
    });

    test("Should use fragment in url with no headers", () {
      final profile = ProfileParser.parse(
        tempFilePath: '',
        profile: ProfileEntity.remote(
          id: const Uuid().v4(),
          active: true,
          name: '',
          url: validExtendedUrl,
          lastUpdate: DateTime.now(),
        ),
      );
      expect(profile.isRight(), true);
      profile.match((l) {}, (r) {
        expect(r is RemoteProfileEntity, true);
        r.map(
          remote: (rp) {
            expect(rp.name, equals("b"));
            expect(rp.url, equals(validExtendedUrl));
            expect(rp.options, isNull);
            expect(rp.subInfo, isNull);
          },
          local: (lp) {},
        );
      });
    });

    test("Should use base64 title in headers", () {
      final headers = <String, List<String>>{
        "profile-title": ["base64:ZXhhbXBsZVRpdGxl"],
        "profile-update-interval": ["1"],
        "connection-test-url": [validBaseUrl],
        "remote-dns-address": [validBaseUrl],
        "subscription-userinfo": ["upload=0;download=1024;total=10240.5;expire=1704054600.55"],
        "profile-web-page-url": [validBaseUrl],
        "support-url": [validSupportUrl],
        "ipinfo-url": [validIpinfoUrl],
      };
      // This fix occurs in the _downloadProfile method within ProfileParser, and the fixed headers are passed to populateHeaders
      final fixedHeaders = headers.map((key, value) {
        if (value.length == 1) return MapEntry(key, value.first);
        return MapEntry(key, value);
      });
      final allHeaders = ProfileParser.populateHeaders(content: '', remoteHeaders: fixedHeaders);
      expect(allHeaders.isRight(), true);
      allHeaders.match((l) {}, (r) {
        expect(r['ipinfo-url'], equals(validIpinfoUrl));
        final profile = ProfileParser.parse(
          tempFilePath: '',
          profile: ProfileEntity.remote(
            id: const Uuid().v4(),
            active: true,
            name: '',
            url: validExtendedUrl,
            lastUpdate: DateTime.now(),
            populatedHeaders: r,
          ),
        );
        expect(profile.isRight(), true);
        profile.match((l) {}, (r) {
          expect(r is RemoteProfileEntity, true);
          r.map(
            remote: (rp) {
              expect(rp.name, equals("exampleTitle"));
              expect(rp.url, equals(validExtendedUrl));
              expect(rp.options, equals(const ProfileOptions(updateInterval: Duration(hours: 1))));
              expect(
                rp.subInfo,
                equals(
                  SubscriptionInfo(
                    upload: 0,
                    download: 1024,
                    total: 10240,
                    expire: DateTime.fromMillisecondsSinceEpoch(1704054600 * 1000),
                  ),
                ),
              );
              expect(rp.webPageUrl, equals(validBaseUrl));
              expect(rp.supportUrl, equals(validSupportUrl));
              // Kept in populatedHeaders only — not a dedicated entity/DB field.
              expect(rp.populatedHeaders?['ipinfo-url'], equals(validIpinfoUrl));
            },
            local: (lp) {},
          );
        });
      });
    });

    test("Should keep web page and support urls without subscription-userinfo", () {
      final headers = <String, List<String>>{
        "profile-title": ["title"],
        "profile-web-page-url": [validBaseUrl],
        "support-url": [validSupportUrl],
      };
      final fixedHeaders = headers.map((key, value) {
        if (value.length == 1) return MapEntry(key, value.first);
        return MapEntry(key, value);
      });
      final allHeaders = ProfileParser.populateHeaders(content: '', remoteHeaders: fixedHeaders);
      expect(allHeaders.isRight(), true);
      allHeaders.match((l) {}, (r) {
        final profile = ProfileParser.parse(
          tempFilePath: '',
          profile: ProfileEntity.remote(
            id: const Uuid().v4(),
            active: true,
            name: '',
            url: validBaseUrl,
            lastUpdate: DateTime.now(),
            populatedHeaders: r,
          ),
        );
        expect(profile.isRight(), true);
        profile.match((l) {}, (r) {
          r.map(
            remote: (rp) {
              expect(rp.subInfo, isNull);
              expect(rp.webPageUrl, equals(validBaseUrl));
              expect(rp.supportUrl, equals(validSupportUrl));
            },
            local: (lp) {},
          );
        });
      });
    });

    test("Should use infinite when given 0 for subscription properties", () {
      final headers = <String, List<String>>{
        "profile-title": ["title"],
        "profile-update-interval": ["1"],
        "subscription-userinfo": ["upload=0;download=1024;total=0;expire=0"],
        "profile-web-page-url": [validBaseUrl],
        "support-url": [validSupportUrl],
      };
      // This fix occurs in the _downloadProfile method within ProfileParser, and the fixed headers are passed to populateHeaders
      final fixedHeaders = headers.map((key, value) {
        if (value.length == 1) return MapEntry(key, value.first);
        return MapEntry(key, value);
      });
      final allHeaders = ProfileParser.populateHeaders(content: '', remoteHeaders: fixedHeaders);
      expect(allHeaders.isRight(), true);
      allHeaders.match((l) {}, (r) {
        final profile = ProfileParser.parse(
          tempFilePath: '',
          profile: RemoteProfileEntity(
            id: const Uuid().v4(),
            active: true,
            name: '',
            url: validBaseUrl,
            lastUpdate: DateTime.now(),
            populatedHeaders: r,
          ),
        );
        expect(profile.isRight(), true);
        profile.match((l) {}, (r) {
          expect(r is RemoteProfileEntity, true);
          r.map(
            remote: (rp) {
              expect(rp.subInfo, isNotNull);
              expect(rp.subInfo!.total, equals(ProfileParser.infiniteTrafficThreshold + 1));
              expect(
                rp.subInfo!.expire,
                equals(DateTime.fromMillisecondsSinceEpoch(ProfileParser.infiniteTimeThreshold * 1000)),
              );
            },
            local: (lp) {},
          );
        });
      });
    });
  });

  group("local profile names", () {
    late Directory tempDirectory;
    late File configFile;

    setUp(() {
      tempDirectory = Directory.systemTemp.createTempSync('profile-name-test-');
      configFile = File('${tempDirectory.path}/config');
    });

    tearDown(() {
      tempDirectory.deleteSync(recursive: true);
    });

    ProfileEntity parseLocal(ProfileEntity profile) => ProfileParser.parse(
      tempFilePath: configFile.path,
      profile: profile,
    ).match((failure) => throw failure, (parsed) => parsed);

    ProfileEntity newProfile({String name = ''}) =>
        ProfileEntity.local(id: const Uuid().v4(), active: true, name: name, lastUpdate: DateTime.now());

    for (final (scheme, outboundType) in [
      ('vless', 'vless'),
      ('trojan', 'trojan'),
      ('ss', 'shadowsocks'),
      ('hy2', 'hysteria2'),
      ('tuic', 'tuic'),
      ('socks', 'socks'),
    ]) {
      test("preserves the imported profile name after editing as JSON ($scheme)", () {
        configFile.writeAsStringSync('$scheme://credential@1.2.3.4:443#My%20Server');
        final imported = parseLocal(newProfile());
        expect(imported.name, 'My Server');

        configFile.writeAsStringSync(
          jsonEncode({
            'outbounds': [
              {'type': outboundType, 'tag': 'My Server', 'server': '1.2.3.4', 'server_port': 8443},
            ],
            'endpoints': [],
          }),
        );
        final saved = parseLocal(imported);
        expect(saved.name, 'My Server');
        expect(saved.userOverride, isNull);
        expect(parseLocal(saved).name, 'My Server');
      });
    }

    test("explicit rename takes precedence over the existing name", () {
      configFile.writeAsStringSync('{"outbounds": []}');
      final profile = newProfile(name: 'My Server').copyWith(userOverride: const UserOverride(name: 'Renamed'));
      expect(parseLocal(profile).name, 'Renamed');
    });

    for (final hasNameOverride in [false, true]) {
      test("keeps a manually renamed profile after saving and reloading (override: $hasNameOverride)", () async {
        final db = Db(NativeDatabase.memory());
        addTearDown(db.close);
        final profile = newProfile(name: 'My Custom Name').copyWith(
          populatedHeaders: const {},
          userOverride: hasNameOverride ? const UserOverride(name: 'My Custom Name') : null,
        );
        await db.into(db.profileEntries).insert(profile.toInsertEntry());

        for (final port in [8443, 9443]) {
          final stored = (await db.select(db.profileEntries).getSingle()).toEntity();
          expect(stored.name, 'My Custom Name');
          configFile.writeAsStringSync(
            jsonEncode({
              'outbounds': [
                {'type': 'trojan', 'tag': 'Original Server Name', 'server': '1.2.3.4', 'server_port': port},
              ],
              'endpoints': [],
            }),
          );
          final saved = parseLocal(stored);
          await db.update(db.profileEntries).write(saved.toUpdateEntry());
          final reloaded = (await db.select(db.profileEntries).getSingle()).toEntity();
          expect(reloaded.name, 'My Custom Name');
          expect(reloaded.userOverride?.name, hasNameOverride ? 'My Custom Name' : null);
        }
      });
    }

    test("profile title takes precedence over the existing name", () {
      configFile.writeAsStringSync('{"outbounds": []}');
      final profile = newProfile(name: 'My Server').copyWith(populatedHeaders: {'profile-title': 'Profile Title'});
      expect(parseLocal(profile).name, 'Profile Title');
    });

    test("a blank existing name still uses the link fragment", () {
      configFile.writeAsStringSync('vless://uuid@1.2.3.4:443#My%20Server');
      expect(parseLocal(newProfile(name: '   ')).name, 'My Server');
    });
  });

  group("content-disposition (#6)", () {
    test("reads the quoted ASCII form", () {
      expect(
        ProfileParser.filenameFromContentDisposition('attachment; filename="MyProfile.txt"'),
        equals("MyProfile.txt"),
      );
    });

    test("decodes the RFC 5987 extended form (non-ASCII)", () {
      const persian = "پروفایل";
      final header = "attachment; filename*=UTF-8''${Uri.encodeComponent(persian)}";
      expect(ProfileParser.filenameFromContentDisposition(header), equals(persian));
    });

    test("prefers the extended form when both are present", () {
      const persian = "پروفایل";
      final header = "attachment; filename=\"fallback.txt\"; filename*=UTF-8''${Uri.encodeComponent(persian)}";
      expect(ProfileParser.filenameFromContentDisposition(header), equals(persian));
    });

    test("falls back to the quoted form on malformed percent-encoding", () {
      expect(
        ProfileParser.filenameFromContentDisposition("attachment; filename=\"safe.txt\"; filename*=UTF-8''%zz%zz"),
        equals("safe.txt"),
      );
    });

    test("accepts the extended form without a charset prefix", () {
      const persian = "پروفایل";
      final header = "attachment; filename*=${Uri.encodeComponent(persian)}";
      expect(ProfileParser.filenameFromContentDisposition(header), equals(persian));
    });

    test("reads the plain unquoted form", () {
      expect(
        ProfileParser.filenameFromContentDisposition("attachment; filename=MyProfile.txt"),
        equals("MyProfile.txt"),
      );
      expect(
        ProfileParser.filenameFromContentDisposition("attachment; filename=My Profile.txt; size=3"),
        equals("My Profile.txt"),
      );
    });

    test("reads the quoted form in any case and with spaces around =", () {
      expect(
        ProfileParser.filenameFromContentDisposition('attachment; Filename = "My Profile.txt"'),
        equals("My Profile.txt"),
      );
    });

    test("returns empty when no filename is present", () {
      expect(ProfileParser.filenameFromContentDisposition("attachment"), equals(""));
    });

    test("parse() uses the decoded content-disposition name", () {
      const persian = "پروفایل";
      final header = "attachment; filename*=UTF-8''${Uri.encodeComponent(persian)}";
      expectRemote(parseRemoteWithHeaders({"content-disposition": header}), (rp) {
        expect(rp.name, equals(persian));
      });
    });
  });

  group("profile-title base64", () {
    test("decodes a padded value", () {
      expect(ProfileParser.decodeBase64Title(base64.encode(utf8.encode("My VPN"))), equals("My VPN"));
    });

    test("decodes a value without padding (previously threw)", () {
      final padded = base64.encode(utf8.encode("Stockholm 1"));
      expect(padded.endsWith("="), isTrue);
      expect(ProfileParser.decodeBase64Title(padded.replaceAll("=", "")), equals("Stockholm 1"));
    });

    test("invalid base64 falls through to the next name source (previously threw)", () {
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "base64:not base64!"}, url: "https://example.com/sub#Fallback"),
        (rp) => expect(rp.name, equals("Fallback")),
      );
    });

    test("parse() uses an unpadded base64 title (previously threw)", () {
      final unpadded = base64.encode(utf8.encode("Stockholm 1")).replaceAll("=", "");
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "base64:$unpadded"}),
        (rp) => expect(rp.name, equals("Stockholm 1")),
      );
    });
  });

  group("subscription-userinfo robustness (#10)", () {
    test("parses a normal header", () {
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=100;download=200;total=1000;expire=1704054600",
        }),
        (rp) {
          expect(rp.subInfo!.upload, equals(100));
          expect(rp.subInfo!.download, equals(200));
          expect(rp.subInfo!.total, equals(1000));
          expect(rp.subInfo!.expire, equals(DateTime.fromMillisecondsSinceEpoch(1704054600 * 1000)));
        },
      );
    });

    test("tolerates a trailing semicolon (previously threw)", () {
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=100;download=200;total=1000;expire=1704054600;",
        }),
        (rp) => expect(rp.subInfo!.total, equals(1000)),
      );
    });

    test("skips a segment without '=' (previously threw)", () {
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=100;garbage;download=200;total=1000;expire=1704054600",
        }),
        (rp) {
          expect(rp.subInfo!.upload, equals(100));
          expect(rp.subInfo!.download, equals(200));
        },
      );
    });

    test("tolerates spaces around separators", () {
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=100; download=200; total=1000; expire=1704054600",
        }),
        (rp) => expect(rp.subInfo!.download, equals(200)),
      );
    });

    test("missing expire keeps usage info with no expiry", () {
      // A real panel header: upload, download and total, no expire.
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=322882069;download=32991859727;total=137438953472",
        }),
        (rp) {
          expect(rp.subInfo!.upload, equals(322882069));
          expect(rp.subInfo!.download, equals(32991859727));
          expect(rp.subInfo!.total, equals(137438953472));
          expect(rp.subInfo!.hasNoExpiry, isTrue);
          expect(rp.subInfo!.isExpired, isFalse);
          expect(
            rp.subInfo!.expire,
            equals(DateTime.fromMillisecondsSinceEpoch(ProfileParser.infiniteTimeThreshold * 1000)),
          );
        },
      );
    });

    test("missing total is treated as unlimited", () {
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=100;download=200;expire=1704054600",
        }),
        (rp) {
          expect(rp.subInfo!.upload, equals(100));
          expect(rp.subInfo!.download, equals(200));
          expect(rp.subInfo!.total, equals(ProfileParser.infiniteTrafficThreshold + 1));
          expect(rp.subInfo!.expire, equals(DateTime.fromMillisecondsSinceEpoch(1704054600 * 1000)));
        },
      );
    });

    test("only upload and download keep usage info and provider links", () {
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=100;download=200",
          "profile-web-page-url": validBaseUrl,
          "support-url": validSupportUrl,
        }),
        (rp) {
          expect(rp.subInfo!.upload, equals(100));
          expect(rp.subInfo!.download, equals(200));
          expect(rp.subInfo!.total, equals(ProfileParser.infiniteTrafficThreshold + 1));
          expect(rp.subInfo!.hasNoExpiry, isTrue);
          expect(rp.webPageUrl, equals(validBaseUrl));
          expect(rp.supportUrl, equals(validSupportUrl));
        },
      );
    });

    test("missing upload/download yields null subInfo but still parses", () {
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "p", "subscription-userinfo": "total=1000;expire=1704054600"}),
        (rp) {
          expect(rp.subInfo, isNull);
          expect(rp.name, equals("p"));
        },
      );
    });

    test("empty header yields null subInfo but still parses", () {
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "p", "subscription-userinfo": ";"}),
        (rp) => expect(rp.subInfo, isNull),
      );
    });

    test("an infinite total is unlimited, not a rejected profile", () {
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=100;download=200;total=1e999;expire=1704054600",
        }),
        (rp) {
          expect(rp.subInfo!.download, equals(200));
          expect(rp.subInfo!.total, equals(ProfileParser.infiniteTrafficThreshold + 1));
          expect(rp.subInfo!.expire, equals(DateTime.fromMillisecondsSinceEpoch(1704054600 * 1000)));
        },
      );
    });

    test("NaN or negative upload yields null subInfo but still parses", () {
      for (final upload in ["NaN", "-1", "-Infinity"]) {
        expectRemote(
          parseRemoteWithHeaders({
            "profile-title": "p",
            "subscription-userinfo": "upload=$upload;download=200;total=1000;expire=1704054600",
          }),
          (rp) {
            expect(rp.subInfo, isNull);
            expect(rp.name, equals("p"));
          },
        );
      }
    });

    test("an expiry beyond DateTime's range is no expiry", () {
      for (final expire in ["9999999999999", "99999999999999999999", "1e999"]) {
        expectRemote(
          parseRemoteWithHeaders({
            "profile-title": "p",
            "subscription-userinfo": "upload=100;download=200;total=1000;expire=$expire",
          }),
          (rp) {
            expect(rp.subInfo!.total, equals(1000));
            expect(
              rp.subInfo!.expire,
              equals(DateTime.fromMillisecondsSinceEpoch(ProfileParser.infiniteTimeThreshold * 1000)),
            );
          },
        );
      }
    });

    test("an expiry that cannot be an instant is no expiry, not expired (#2356)", () {
      for (final expire in ["1", "7", "30", "999999999"]) {
        expectRemote(
          parseRemoteWithHeaders({
            "profile-title": "p",
            "subscription-userinfo": "upload=0;download=0;total=5368709120;expire=$expire",
          }),
          (rp) {
            expect(rp.subInfo!.isExpired, isFalse, reason: "expire=$expire");
            expect(rp.subInfo!.hasNoExpiry, isTrue, reason: "expire=$expire");
            expect(
              rp.subInfo!.expire,
              equals(DateTime.fromMillisecondsSinceEpoch(ProfileParser.infiniteTimeThreshold * 1000)),
            );
          },
        );
      }
    });

    test("a real expiry is kept, past or future (#2356)", () {
      final inSevenDays = DateTime.now().add(const Duration(days: 7)).millisecondsSinceEpoch ~/ 1000;
      for (final (expire, expired) in [(inSevenDays, false), (ProfileParser.minimumExpireTimestamp, true)]) {
        expectRemote(
          parseRemoteWithHeaders({
            "profile-title": "p",
            "subscription-userinfo": "upload=0;download=0;total=5368709120;expire=$expire",
          }),
          (rp) {
            expect(rp.subInfo!.expire, equals(DateTime.fromMillisecondsSinceEpoch(expire * 1000)));
            expect(rp.subInfo!.isExpired, equals(expired));
            expect(rp.subInfo!.hasNoExpiry, isFalse);
          },
        );
      }
    });

    test("decimals are truncated to int", () {
      expectRemote(
        parseRemoteWithHeaders({
          "profile-title": "p",
          "subscription-userinfo": "upload=0;download=1024;total=10240.5;expire=1704054600.55",
        }),
        (rp) {
          expect(rp.subInfo!.total, equals(10240));
          expect(rp.subInfo!.expire, equals(DateTime.fromMillisecondsSinceEpoch(1704054600 * 1000)));
        },
      );
    });
  });

  group("profile-update-interval robustness (#11)", () {
    test("valid integer sets the update interval", () {
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "p", "profile-update-interval": "6"}),
        (rp) => expect(rp.options, equals(const ProfileOptions(updateInterval: Duration(hours: 6)))),
      );
    });

    test("non-integer is ignored and the profile still parses (previously threw)", () {
      expectRemote(parseRemoteWithHeaders({"profile-title": "p", "profile-update-interval": "abc"}), (rp) {
        expect(rp.options, isNull);
        expect(rp.name, equals("p"));
      });
    });

    test("decimal is ignored (integer-hours convention)", () {
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "p", "profile-update-interval": "1.5"}),
        (rp) => expect(rp.options, isNull),
      );
    });

    // a number of hours past what a Duration holds made a wrong, even negative, interval
    test("a huge interval is held to a year", () {
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "p", "profile-update-interval": "999999999999999"}),
        (rp) =>
            expect(rp.options, equals(const ProfileOptions(updateInterval: Duration(hours: maxUpdateIntervalHours)))),
      );
    });

    test("zero or negative is ignored", () {
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "p", "profile-update-interval": "0"}),
        (rp) => expect(rp.options, isNull),
      );
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "p", "profile-update-interval": "-3"}),
        (rp) => expect(rp.options, isNull),
      );
    });
  });

  group("name hierarchy blank-consistency (#C)", () {
    // %20%20 decodes to two spaces, i.e. a whitespace-only content-disposition name.
    const whitespaceContentDisposition = "attachment; filename*=UTF-8''%20%20";

    test("whitespace content-disposition falls through to the url fragment", () {
      expectRemote(
        parseRemoteWithHeaders({
          "content-disposition": whitespaceContentDisposition,
        }, url: "https://example.com/config#RealName"),
        (rp) => expect(rp.name, equals("RealName")),
      );
    });

    test("whitespace content-disposition falls through to the url filename", () {
      expectRemote(
        parseRemoteWithHeaders({
          "content-disposition": whitespaceContentDisposition,
        }, url: "https://example.com/myconfig.json"),
        (rp) => expect(rp.name, equals("myconfig")),
      );
    });

    test("whitespace userOverride name falls through to profile-title", () {
      expectRemote(
        parseRemoteWithHeaders({"profile-title": "RealTitle"}, userOverride: const UserOverride(name: "   ")),
        (rp) => expect(rp.name, equals("RealTitle")),
      );
    });

    test("the url fragment is shown decoded, not percent-encoded", () {
      expectRemote(parseRemoteWithHeaders({}, url: "https://example.com/sub#My%20VPN"), (rp) {
        expect(rp.name, equals("My VPN"));
      });
    });

    test("the name from the url path does not carry its query token", () {
      expectRemote(parseRemoteWithHeaders({}, url: "https://example.com/sub?token=secret123"), (rp) {
        expect(rp.name, equals("sub"));
      });
      expectRemote(parseRemoteWithHeaders({}, url: "https://example.com/?token=secret123"), (rp) {
        expect(rp.name, equals("Remote Profile"));
      });
    });

    test("a name from the url path is decoded, without its extension and query", () {
      expectRemote(parseRemoteWithHeaders({}, url: "https://example.com/My%20VPN.txt?token=a/secret123"), (rp) {
        expect(rp.name, equals("My VPN"));
      });
    });

    test("a link without a path is named after its host alone", () {
      expectRemote(parseRemoteWithHeaders({}, url: "https://user:pass@example.com:8443?token=secret123"), (rp) {
        expect(rp.name, equals("example.com:8443"));
      });
    });

    test("a name that is not percent-encoded UTF-8 does not fail the profile", () {
      expectRemote(parseRemoteWithHeaders({}, url: "https://example.com/sub#%D3%E6"), (rp) {
        expect(rp.name, equals("%D3%E6"));
      });
      expectRemote(parseRemoteWithHeaders({}, url: "https://example.com/%D3%E6?token=secret123"), (rp) {
        expect(rp.name, equals("%D3%E6"));
      });
    });

    test("a header right after a byte order mark is read", () {
      final headers = ProfileParser.populateHeaders(content: "\uFEFF#profile-title: Marked\nvless://id@example.com:443");
      expect(headers.getOrElse((l) => fail('populate failed: $l'))['profile-title'], equals('Marked'));
    });

    test("headers after many blank lines and spaces are read", () {
      final headers = ProfileParser.populateHeaders(
        content:
            "${'\n' * 12}  #profile-title: Marked\n#subscription-userinfo: upload=1; download=2\nvless://id@example.com:443",
      );
      expect(headers.isRight(), isTrue);
      headers.match((l) => fail('populate failed: $l'), (h) {
        expect(h['profile-title'], equals('Marked'));
        expect(h['subscription-userinfo'], equals('upload=1; download=2'));
      });
    });

    test("a trailing slash does not hide the last path segment", () {
      expectRemote(parseRemoteWithHeaders({}, url: "https://example.com/sub/"), (rp) {
        expect(rp.name, equals("sub"));
      });
      expectRemote(parseRemoteWithHeaders({}, url: "https://example.com/My%20VPN//?token=secret123"), (rp) {
        expect(rp.name, equals("My VPN"));
      });
    });

    test("a repeated remote header keeps its first value that is not blank", () {
      final headers = ProfileParser.populateHeaders(
        content: '',
        remoteHeaders: {
          "profile-title": ["First", "Second"],
          "support-url": ["", "https://example.com/help"],
        },
      ).getOrElse((l) => fail('populate failed: $l'));
      expect(headers, equals({"profile-title": "First", "support-url": "https://example.com/help"}));
    });

    test("a blank remote header does not hide the one in the body, another does", () {
      final cases = <(Object, String)>[
        ("", "Body"),
        ("  ", "Body"),
        (["", " "], "Body"),
        ("Remote", "Remote"),
      ];
      for (final (remote, title) in cases) {
        final headers = ProfileParser.populateHeaders(
          content: "#profile-title: Body\nvless://id@example.com:443",
          remoteHeaders: {"profile-title": remote},
        ).getOrElse((l) => fail('populate failed: $l'));
        expect(headers['profile-title'], equals(title), reason: "remote: $remote");
      }
    });

    test("all-blank sources fall back to Remote Profile", () {
      expectRemote(
        parseRemoteWithHeaders({"content-disposition": whitespaceContentDisposition}),
        (rp) => expect(rp.name, equals("Remote Profile")),
      );
    });
  });

  group("profileOverride - extra-security header", () {
    test("warp header sets extra_security + warp mode", () {
      final o = decodeOverride(headers: {"extra-security": "warp"});
      expect(o["chain-status"], equals("extra_security"));
      expect((o["extra-security"] as Map)["mode"], equals("warp_auto"));
    });

    test("psiphon header sets psiphon mode", () {
      final o = decodeOverride(headers: {"extra-security": "psiphon"});
      expect((o["extra-security"] as Map)["mode"], equals("psiphon"));
    });

    test("a list of modes is not the documented format, so it is ignored", () {
      final o = decodeOverride(headers: {"extra-security": "warp,psiphon"});
      expect(o.containsKey("chain-status"), isFalse);
      expect(o.containsKey("extra-security"), isFalse);
    });

    test("wrong case is not the documented format, so it is ignored", () {
      expect(decodeOverride(headers: {"extra-security": "WARP"}).containsKey("extra-security"), isFalse);
    });

    test("profile mode is never accepted from a subscription", () {
      expect(decodeOverride(headers: {"extra-security": "profile"}).containsKey("extra-security"), isFalse);
    });

    test("invalid value is ignored (no chain-status, no raw leak)", () {
      final o = decodeOverride(headers: {"extra-security": "garbage"});
      expect(o.containsKey("chain-status"), isFalse);
      expect(o.containsKey("extra-security"), isFalse);
    });

    test("UserOverride enables warp without a header", () {
      final o = decodeOverride(userOverride: const UserOverride(extraSecurity: "warp"));
      expect((o["extra-security"] as Map)["mode"], equals("warp_auto"));
    });

    test("UserOverride takes precedence over the header", () {
      final o = decodeOverride(
        headers: {"extra-security": "warp"},
        userOverride: const UserOverride(extraSecurity: "psiphon"),
      );
      expect((o["extra-security"] as Map)["mode"], equals("psiphon"));
    });

    test("invalid UserOverride value falls back to the header", () {
      final o = decodeOverride(
        headers: {"extra-security": "warp"},
        userOverride: const UserOverride(extraSecurity: "garbage"),
      );
      expect((o["extra-security"] as Map)["mode"], equals("warp_auto"));
    });
  });

  // #3124: a chain of the profile's own
  group("profileOverride - the user's chain", () {
    test("each choice is sent alone: the hop's mode comes from the settings", () {
      for (final chain in ChainStatus.values) {
        final o = decodeOverride(userOverride: UserOverride(chain: chain));
        expect(o["chain-status"], equals(chain.key));
        expect(o.containsKey("extra-security"), isFalse);
      }
    });

    test("it wins over the subscription's header and the mode the profile was added with", () {
      final o = decodeOverride(
        headers: {"extra-security": "warp"},
        userOverride: const UserOverride(extraSecurity: "psiphon", chain: ChainStatus.off),
      );
      expect(o["chain-status"], equals("off"));
      expect(o.containsKey("extra-security"), isFalse);
    });

    test("without a choice nothing is sent, so the settings' chain runs", () {
      expect(decodeOverride(userOverride: const UserOverride()).containsKey("chain-status"), isFalse);
    });

    test("a subscription can not choose it", () {
      final o = decodeOverride(headers: {"chain": "unblocker", "unblocker": "warp"});
      expect(o.containsKey("chain-status"), isFalse);
      expect(o.containsKey("unblocker"), isFalse);
    });

    // #3133: the profile the hop goes through, for this profile alone
    test("the profile picked for the hop is sent for the chain that is on, and only then", () {
      const hop = {
        "mode": "profile",
        "profile": {"id": "b"},
      };
      Map<String, dynamic> sent(ChainStatus? chain) =>
          decodeOverride(userOverride: UserOverride(chain: chain, chainProfileId: "b"));
      expect(sent(ChainStatus.extraSecurity)["extra-security"], equals(hop));
      expect(sent(ChainStatus.extraSecurity).containsKey("unblocker"), isFalse);
      expect(sent(ChainStatus.unblocker)["unblocker"], equals(hop));
      expect(sent(ChainStatus.unblocker).containsKey("extra-security"), isFalse);
      for (final chain in [ChainStatus.off, null]) {
        expect(sent(chain).containsKey("unblocker"), isFalse);
        expect(sent(chain).containsKey("extra-security"), isFalse);
      }
    });

    test("the picked hop keeps the settings' other options of the chain", () {
      final merged = ProfileParser.applyProfileOverride(
        {
          "unblocker": {
            "mode": "warp_auto",
            "warp": {"mtu": 1280},
            "profile": {"id": "a"},
          },
        },
        ProfileParser.profileOverride(
          populatedHeaders: null,
          userOverride: const UserOverride(chain: ChainStatus.unblocker, chainProfileId: "b"),
        ),
      );
      expect(merged["unblocker"], {
        "mode": "profile",
        "warp": {"mtu": 1280},
        "profile": {"id": "b"},
      });
    });
  });

  group("profileOverride - fragment header", () {
    test("empty fragment does not enable fragmentation", () {
      expect(decodeOverride(headers: {"fragment": ""}).containsKey("tls-tricks"), isFalse);
    });

    test("a full size,sleep,method triplet is applied", () {
      final tls = decodeOverride(headers: {"fragment": "2-4,10-20,tlshello"})["tls-tricks"] as Map;
      expect(tls["enable-fragment"], isTrue);
      expect(tls["fragment-packets"], equals("tlshello"));
      expect(tls["fragment-size"], equals("2-4"));
      expect(tls["fragment-sleep"], equals("10-20"));
    });

    test("a leading tlshello token shifts size and sleep", () {
      final tls = decodeOverride(headers: {"fragment": "tlshello,2-4,10-20"})["tls-tricks"] as Map;
      expect(tls["fragment-size"], equals("2-4"));
      expect(tls["fragment-sleep"], equals("10-20"));
    });

    test("an incomplete value is ignored, exactly like a proxy link", () {
      // size and sleep only — the proxy parser needs a third part too.
      expect(decodeOverride(headers: {"fragment": "2-4,10-20"}).containsKey("tls-tricks"), isFalse);
      // size only
      expect(decodeOverride(headers: {"fragment": "2-4"}).containsKey("tls-tricks"), isFalse);
    });

    test("a malformed size or sleep is ignored", () {
      expect(decodeOverride(headers: {"fragment": "abc,def,tlshello"}).containsKey("tls-tricks"), isFalse);
      expect(decodeOverride(headers: {"fragment": "2-4,def,tlshello"}).containsKey("tls-tricks"), isFalse);
    });

    test("UserOverride enables fragmentation with the user's own settings", () {
      final tls = decodeOverride(userOverride: const UserOverride(enableFragment: true))["tls-tricks"] as Map;
      expect(tls["enable-fragment"], isTrue);
      // no packets/size/sleep: the user's configured values apply
      expect(tls.containsKey("fragment-packets"), isFalse);
      expect(tls.containsKey("fragment-size"), isFalse);
      expect(tls.containsKey("fragment-sleep"), isFalse);
    });

    test("UserOverride takes precedence over the header", () {
      final tls =
          decodeOverride(
                headers: {"fragment": "2-4,10-20,tlshello"},
                userOverride: const UserOverride(enableFragment: true),
              )["tls-tricks"]
              as Map;
      expect(tls["enable-fragment"], isTrue);
      expect(tls.containsKey("fragment-size"), isFalse);
    });

    test("no fragment source leaves tls-tricks unset", () {
      expect(decodeOverride(headers: {}).containsKey("tls-tricks"), isFalse);
    });
  });

  group("profileOverride - block-quic header (#2735)", () {
    test("false, 0 or off turns it off, as a bool", () {
      expect(decodeOverride(headers: {"block-quic": "false"})["block-quic"], isFalse);
      expect(decodeOverride(headers: {"block-quic": " 0 "})["block-quic"], isFalse);
      expect(decodeOverride(headers: {"block-quic": "OFF"})["block-quic"], isFalse);
    });

    test("anything else is no header: a subscription cannot turn it on against the user", () {
      for (final value in ["true", "1", "yes", "", "quic"]) {
        expect(decodeOverride(headers: {"block-quic": value}).containsKey("block-quic"), isFalse, reason: value);
      }
    });

    test("no header leaves it unset", () {
      expect(decodeOverride(headers: {}).containsKey("block-quic"), isFalse);
    });

    test("is kept from the HTTP headers and from a content line", () {
      final remote = ProfileParser.populateHeaders(content: '', remoteHeaders: {"block-quic": "true"});
      expect(remote.getOrElse((_) => {})["block-quic"], "true");
      final content = ProfileParser.populateHeaders(content: "#block-quic: true\nvless://x@1.2.3.4:443#a");
      expect(content.getOrElse((_) => {})["block-quic"], "true");
    });
  });

  group("profileOverride - connection-test-url header (#2591)", () {
    test("an http(s) URL is the profile's test URL", () {
      expect(
        decodeOverride(headers: {"connection-test-url": " https://example.org/ "})["connection-test-url"],
        "https://example.org/",
      );
      expect(
        decodeOverride(headers: {"connection-test-url": "http://example.org"})["connection-test-url"],
        "http://example.org",
      );
    });

    test("anything else is no header", () {
      for (final value in ["", "example.org", "ftp://example.org", "https://", "not a url"]) {
        expect(
          decodeOverride(headers: {"connection-test-url": value}).containsKey("connection-test-url"),
          isFalse,
          reason: value,
        );
      }
    });

    test("is kept from the HTTP headers and from a content line", () {
      final remote = ProfileParser.populateHeaders(
        content: '',
        remoteHeaders: {"connection-test-url": "https://example.org"},
      );
      expect(remote.getOrElse((_) => {})["connection-test-url"], "https://example.org");
      final content = ProfileParser.populateHeaders(
        content: "//connection-test-url: https://example.org\nvless://x@1.2.3.4:443#a",
      );
      expect(content.getOrElse((_) => {})["connection-test-url"], "https://example.org");
    });
  });

  group("profileOverride - old boolean headers are dropped", () {
    test("enable-warp is ignored", () {
      expect(decodeOverride(headers: {"enable-warp": "true"}).containsKey("chain-status"), isFalse);
    });

    test("enable-fragment is ignored", () {
      expect(decodeOverride(headers: {"enable-fragment": "true"}).containsKey("tls-tricks"), isFalse);
    });
  });

  group("populateHeaders - fragment/extra-security intake", () {
    Map<String, dynamic> populate(Map<String, dynamic> remoteHeaders) =>
        ProfileParser.populateHeaders(content: '', remoteHeaders: remoteHeaders).getOrElse((_) => <String, dynamic>{});

    test("empty fragment header is dropped", () {
      expect(populate({"fragment": ""}).containsKey("fragment"), isFalse);
    });

    test("extra-security header is kept", () {
      expect(populate({"extra-security": "warp"})["extra-security"], equals("warp"));
    });

    test("old enable-warp header is not kept", () {
      expect(populate({"enable-warp": "true"}).containsKey("enable-warp"), isFalse);
    });

    test("empty non-fragment header is dropped", () {
      expect(populate({"profile-title": ""}).containsKey("profile-title"), isFalse);
    });
  });

  group('ProfileParser.protocol', () {
    test('known schemes keep their labels', () {
      expect(ProfileParser.protocol('vless://uuid@1.2.3.4:443'), 'VLESS');
      expect(ProfileParser.protocol('vless://uuid@1.2.3.4:443#My%20Server'), 'My Server');
    });

    // #3211
    test('a name that is not percent-encoded UTF-8 is kept as it is, and does not fail the profile', () {
      expect(ProfileParser.protocol('vless://uuid@1.2.3.4:443#Caf%E9'), 'Caf%E9');
      expect(ProfileParser.protocol('vless://uuid@1.2.3.4:443#100%zz'), '100%zz');
    });

    test('other link schemes use the scheme instead of Unknown', () {
      expect(ProfileParser.protocol('psiphon://'), 'Psiphon');
      expect(ProfileParser.protocol('anytls://pass@1.2.3.4:443'), 'Anytls');
      expect(ProfileParser.protocol('naive+https://u:p@1.2.3.4:443'), 'Naive');
      expect(ProfileParser.protocol('socks://u:p@1.2.3.4:1080'), 'SOCKS');
    });

    test('an OpenVPN profile, as a file or a link', () {
      expect(
        ProfileParser.protocol(
          'client\ndev tun\nremote vpn.example.com 1194\n<ca>\n-----BEGIN CERTIFICATE-----\n</ca>',
        ),
        'OpenVPN',
      );
      expect(ProfileParser.protocol('ovpn://Y2xpZW50'), 'OpenVPN');
      expect(ProfileParser.protocol('ovpn://Y2xpZW50#Office'), 'Office');
    });

    test('other link schemes prefer the link name', () {
      expect(ProfileParser.protocol('psiphon://#Iran%20Psiphon'), 'Iran Psiphon');
    });

    test('non-link content stays Unknown', () {
      expect(ProfileParser.protocol('proxies:\n  - name: a'), 'Unknown');
      expect(ProfileParser.protocol('just some text'), 'Unknown');
    });
  });
}
