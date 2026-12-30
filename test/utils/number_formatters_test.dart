import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/utils/number_formatters.dart';

const _mb = 1024 * 1024;
const _gb = 1024 * _mb;

void main() {
  test('sizes and speeds are in KB, MB and GB, left to right in every language', () {
    expect(0.size(), '\u20660 B\u2069');
    expect(1536.size(), '\u20661.5 KB\u2069');
    expect((75.07 * _mb).round().size(), '\u206675.07 MB\u2069');
    expect((2 * _gb).size(), '\u20662 GB\u2069');
    expect((2048 * _gb).size(), '\u20662 TB\u2069');
    expect((3 * _mb ~/ 2).speed(), '\u20661.5 MB/s\u2069');
  });

  test('the used and the total traffic are both in GB', () {
    expect((14.58 * _gb).round().sizeOf(50 * _gb), '14.58 GB / 50 GB');
    expect((512 * _mb).sizeGB(), '0.5 GB');
  });
}
