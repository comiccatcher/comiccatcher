// Publication dates in the current language (intl): its month names and
// their order with the year. English is Python's (metadata_parity_test).

import 'package:comiccatcher_flutter/core/metadata/formatting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  test('English: month and year, either alone, short forms', () {
    Intl.withLocale('en', () {
      expect(formatPublicationDate(3, 2024), 'March 2024');
      expect(formatPublicationDate('3', '2024', short: true), 'Mar 2024');
      expect(formatPublicationDate(3, null), 'March');
      expect(formatPublicationDate(null, 2024), '2024');
      expect(formatPublicationDate(13, 2024), '2024', reason: 'no such month');
      expect(formatPublicationDate(3, 'c. 1950'), 'March c. 1950', reason: 'a year that is not a number, as written');
    });
  });

  test("another language: its month names, in its order", () {
    Intl.withLocale('fr', () {
      expect(formatPublicationDate(1, 2024), 'janvier 2024');
      expect(formatPublicationDate(1, null), 'janvier');
    });
    Intl.withLocale('ja', () => expect(formatPublicationDate(1, 2024), '2024年1月'));
  });
}
