import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/features/profile/widget/profile_tile.dart';

// #2674: the profiles list says when each subscription last updated.
void main() {
  final t = AppLocale.en.buildSync();
  final now = DateTime(2026, 12, 13, 12);

  String ago(Duration d) => profileUpdatedAgo(t, now.subtract(d), now);

  test('names the largest whole unit', () {
    expect(ago(const Duration(seconds: 30)), 'Updated just now');
    expect(ago(const Duration(minutes: 1)), 'Updated 1 minute ago');
    expect(ago(const Duration(minutes: 59, seconds: 59)), 'Updated 59 minutes ago');
    expect(ago(const Duration(hours: 3, minutes: 40)), 'Updated 3 hours ago');
    expect(ago(const Duration(days: 1)), 'Updated 1 day ago');
    expect(ago(const Duration(days: 40)), 'Updated 40 days ago');
  });

  test('a time ahead of now, after the clock moved back, is just now', () {
    expect(profileUpdatedAgo(t, now.add(const Duration(hours: 2)), now), 'Updated just now');
  });

  // beside the name, in a few letters
  test('the short form names the largest whole unit in one letter', () {
    String short(Duration d) => profileUpdatedAgoShort(t, now.subtract(d), now);
    expect(short(const Duration(seconds: 30)), 'now');
    expect(short(const Duration(minutes: 2)), '2m');
    expect(short(const Duration(hours: 3, minutes: 40)), '3h');
    expect(short(const Duration(days: 5)), '5d');
    expect(profileUpdatedAgoShort(t, now.add(const Duration(hours: 2)), now), 'now');
  });
}
