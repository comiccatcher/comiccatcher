// formatRanges and wholeIssueNumber against Python's format_ranges and its
// str.isdigit() test (expected values from running the Python).

import 'package:comiccatcher_flutter/core/metadata/formatting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formatRanges matches Python format_ranges', () {
    const cases = <List<int>, String>{
      [1]: '1',
      [1, 2]: '1,2',
      [1, 2, 3]: '1-3',
      [1, 2, 3, 4, 5, 7]: '1-5,7',
      [7, 3, 4, 1]: '1,3,4,7',
      [5, 5, 6]: '5,6',
      [1, 3, 5]: '1,3,5',
      [1, 2, 4, 5, 6, 9, 10, 12]: '1,2,4-6,9,10,12',
      [0, 1, 2]: '0-2',
      []: '',
    };
    cases.forEach((nums, expected) => expect(formatRanges(nums), expected, reason: '$nums'));
  });

  test('wholeIssueNumber: digits only, as str.isdigit()', () {
    expect(wholeIssueNumber('1'), 1);
    expect(wholeIssueNumber('01'), 1);
    for (final v in ['1.5', '-1', '12a', '', ' 3', null]) {
      expect(wholeIssueNumber(v), isNull, reason: '$v');
    }
  });
}
