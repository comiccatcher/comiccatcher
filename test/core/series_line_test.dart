// The series line ("Series #N") beside a catalog book's title: shown
// unless the title already says it. Titles made up, shaped as servers send
// them (series and number in the title; a story title; a file name).

import 'package:comiccatcher_flutter/core/metadata/formatting.dart';
import 'package:comiccatcher_flutter/core/metadata/publication_summary.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('seriesInTitle: the title already names the series and its number', () {
    for (final (title, series, position) in [
      ('Night Owl (2031) #007', 'Night Owl', 7),
      ('Night Owl #7', 'Night Owl', 7.0),
      ('Night Owl 7', 'Night Owl', '7'),
      // A colon in the series, a dash in a file name.
      ('Moth Girl: Harbor (2031) #2', 'Moth Girl: Harbor', 2),
      ('Moth Girl - Harbor #002 (2032)', 'Moth Girl: Harbor', 2),
      ('Night Owl #1.5', 'Night Owl', 1.5),
      // A number in brackets that isn't a year still counts.
      ('Night Owl (7)', 'Night Owl', 7),
      ('Night Owl 2099 #3', 'Night Owl 2099', 3),
      ('Night Owl', 'Night Owl', null),
      ('NIGHT-OWL no. 4', 'Night Owl', 4),
      // The year in the series' name, elsewhere (or not at all) in the title.
      ('Night Owl #004 (2031)', 'Night Owl (2031)', 4),
      ('Night Owl #4', 'Night Owl (2031)', 4),
    ]) {
      test('$title / $series #$position', () {
        expect(seriesInTitle(title, series, position), isTrue);
        expect(selectiveSeriesText(title, series, position), isNull);
      });
    }
  });

  group('seriesInTitle: it does not', () {
    for (final (title, series, position, why) in [
      ('Night Owlet #1', 'Night Owl', 1, 'a longer word'),
      ('Night Owl #15', 'Night Owl', 5, 'another number'),
      ('Night Owl (2005) #1', 'Night Owl', 2005, 'the number only as the year'),
      ('Night Owl 2099 #1', 'Night Owl 2099', 2099, "the number only in the series' name"),
      ('The Long Night', 'Night Owl', 3, 'a story title'),
      ('Night Owl', 'Night Owl', 3, 'no number'),
      ('Owl Night #3', 'Night Owl', 3, 'the words out of order'),
    ]) {
      test('$title / $series #$position: $why', () {
        expect(seriesInTitle(title, series, position), isFalse);
        expect(selectiveSeriesText(title, series, position), isNotNull);
      });
    }
  });

  test('the series line: the name, then the number (no trailing .0)', () {
    expect(selectiveSeriesText('The Long Night', 'Night Owl', 3.0), 'Night Owl #3');
    expect(selectiveSeriesText('The Long Night', 'Night Owl', null), 'Night Owl');
  });

  group('seriesFirstHeading (Label Focus: Series)', () {
    const owl = Collection(name: 'Night Owl', position: 7);
    test("the series and number lead; the server's title, then its subtitle, under them", () {
      expect(seriesFirstHeading('The Long Night', null, owl), (title: 'Night Owl #7', subtitle: 'The Long Night'));
      expect(seriesFirstHeading('The Long Night', 'Part One', owl),
          (title: 'Night Owl #7', subtitle: 'The Long Night\nPart One'));
    });
    test('the title stays when it already names them, or there is no series', () {
      expect(seriesFirstHeading('Night Owl #007 (2031)', null, owl), isNull);
      expect(seriesFirstHeading('The Long Night', null, null), isNull);
    });
    test('the title stays when the series has no number (as OPDS 1.2 series)', () {
      expect(seriesFirstHeading('The Long Night', null, const Collection(name: 'Night Owl')), isNull);
    });
  });
}
