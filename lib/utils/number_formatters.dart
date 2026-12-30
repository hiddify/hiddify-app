import 'package:humanizer/humanizer.dart';

/// Sizes in steps of 1024, with the units people know: KB, MB and GB, not KiB, MiB and GiB.
extension ByteFormatter on int {
  static final _sizeFormat = InformationSizeFormat(pattern: '0.## u');
  static final _sizeOfFormat = InformationSizeFormat(
    pattern: '0.## u',
    permissibleValueUnits: {InformationUnit.gibibyte},
  );
  static final _rateFormat = InformationRateFormat(pattern: "0.## u'/'r", permissibleRateUnits: {RateUnit.second});

  static String _plainUnit(String text) => text.replaceFirst('iB', 'B');

  /// Left to right in every language: in a right-to-left text the unit stood before the number.
  static String _ltr(String text) => '\u2066$text\u2069';

  /// "75.07 MB", in the unit that fits.
  String size() => _ltr(_plainUnit(_sizeFormat.format(bytes())));

  /// "14.58 GB", always in GB.
  String sizeGB() => _plainUnit(_sizeOfFormat.format(bytes()));

  /// "14.58 GB / 50 GB", for a text that is itself left to right.
  String sizeOf(int total) => "${sizeGB()} / ${total.sizeGB()}";

  bool isInfinitSize() => bytes().terabytes.toDouble() > 10;

  /// "1.5 MB/s".
  String speed() => _ltr(_plainUnit(_rateFormat.format(bytes().per(const Duration(seconds: 1)))));
}
