/// Deciding light vs dark from the local clock.
///
/// Light runs from [lightFromHour] (inclusive) to [darkFromHour] (exclusive);
/// the rest of the day is dark. The window may wrap past midnight (a night
/// owl's light-from 20:00, dark-from 04:00 works). Equal hours mean always
/// light, the least surprising reading of an empty dark window.
bool isDarkByTime(DateTime now, {int lightFromHour = 7, int darkFromHour = 19}) {
  final hour = now.hour;
  if (lightFromHour == darkFromHour) return false;
  final isLight = lightFromHour < darkFromHour
      ? hour >= lightFromHour && hour < darkFromHour
      : hour >= lightFromHour || hour < darkFromHour;
  return !isLight;
}

/// When the answer next flips, so a timer can sleep until then instead of
/// polling. Always strictly after [now].
DateTime nextTimeBoundary(DateTime now, {int lightFromHour = 7, int darkFromHour = 19}) {
  DateTime at(int hour, int dayOffset) => DateTime(now.year, now.month, now.day + dayOffset, hour);
  final candidates = [at(lightFromHour, 0), at(darkFromHour, 0), at(lightFromHour, 1), at(darkFromHour, 1)]..sort();
  return candidates.firstWhere((c) => c.isAfter(now));
}
