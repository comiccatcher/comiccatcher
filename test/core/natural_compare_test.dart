import 'package:comiccatcher_flutter/core/util/natural_compare.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _sorted(List<String> l) => [...l]..sort(naturalCompare);

void main() {
  test('issue numbers by value', () {
    expect(_sorted(['Batman #10', 'Batman #2', 'Batman #1', 'Batman #100']),
        ['Batman #1', 'Batman #2', 'Batman #10', 'Batman #100']);
  });

  test('case-insensitive: lower and upper case together', () {
    expect(_sorted(['batman #2', 'Zatanna', 'Batman #1', 'aquaman']), ['aquaman', 'Batman #1', 'batman #2', 'Zatanna']);
  });

  test('leading zeros and years: by value', () {
    expect(_sorted(['X #010', 'X #9', 'X (2019) #1', 'X (1964) #1']), ['X #9', 'X #010', 'X (1964) #1', 'X (2019) #1']);
    expect(naturalCompare('X #001', 'X #1'), isNot(0), reason: 'still a total order');
  });

  test('a shorter name first; equal names equal', () {
    expect(_sorted(['Batman Beyond', 'Batman']), ['Batman', 'Batman Beyond']);
    expect(naturalCompare('Batman', 'Batman'), 0);
  });

  test('long digit runs do not overflow', () {
    expect(naturalCompare('a 123456789012345678901', 'a 99'), greaterThan(0));
  });
}
