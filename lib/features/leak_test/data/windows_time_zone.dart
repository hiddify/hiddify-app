import 'dart:ffi';

import 'package:ffi/ffi.dart';

/// DYNAMIC_TIME_ZONE_INFORMATION's TimeZoneKeyName: the registry's name of the zone, the same in
/// every language, where the standard name is translated.
String? windowsTimeZoneKey() {
  final kernel32 = DynamicLibrary.open('kernel32.dll');
  final get = kernel32.lookupFunction<Uint32 Function(Pointer<Uint8>), int Function(Pointer<Uint8>)>(
    'GetDynamicTimeZoneInformation',
  );
  // Bias 4, StandardName 64, StandardDate 16, StandardBias 4, DaylightName 64, DaylightDate 16,
  // DaylightBias 4, TimeZoneKeyName 256 (at 172), DynamicDaylightTimeDisabled 1: 432 aligned
  final info = calloc<Uint8>(432);
  try {
    if (get(info) == 0xFFFFFFFF) return null; // TIME_ZONE_ID_INVALID
    final name = (info + 172).cast<Utf16>().toDartString();
    return name.isEmpty ? null : name;
  } finally {
    calloc.free(info);
  }
}
