// The keyboard cursor's moves across grids and ribbons.

import 'package:comiccatcher_flutter/core/feed/card_cursor.dart';
import 'package:flutter_test/flutter_test.dart';

/// A ribbon of 6, a collapsed section, a grid of 10 in 4 columns.
const List<CardSectionShape> _page = [
  CardSectionShape.ribbon(6),
  CardSectionShape.grid(0, 4),
  CardSectionShape.grid(10, 4),
];

CardSpot _at(int section, int index) => (section: section, index: index);

/// Entering a section lands on index 2 (down) or 7 (up), as the screen
/// would say; [entered] records each call.
final List<(int, bool)> entered = [];
int _entry(int section, {required bool down}) {
  entered.add((section, down));
  return down ? 2 : 7;
}

CardSpot? _move(CardSpot from, CardMove move) => moveCardCursor(_page, from, move, _entry);

void main() {
  setUp(entered.clear);

  test('left and right: within the section, wrapping grid rows, stopping at its ends', () {
    expect(_move(_at(0, 2), CardMove.right), _at(0, 3));
    expect(_move(_at(0, 5), CardMove.right), isNull, reason: "a ribbon's end");
    expect(_move(_at(0, 0), CardMove.left), isNull);
    expect(_move(_at(2, 3), CardMove.right), _at(2, 4), reason: "a row's end goes on to the next row");
    expect(_move(_at(2, 9), CardMove.right), isNull, reason: "the grid's end, not the next section");
  });

  test("a row's start and a section's top row (TV mode's ways off the cards)", () {
    expect(atRowStart(_page, _at(0, 0)), isTrue);
    expect(atRowStart(_page, _at(0, 1)), isFalse, reason: 'a ribbon is one row');
    expect(atRowStart(_page, _at(2, 4)), isTrue, reason: "a grid's second row");
    expect(atRowStart(_page, _at(2, 5)), isFalse);
    expect(atSectionTop(_page, _at(0, 5)), isTrue, reason: 'all of a ribbon');
    expect(atSectionTop(_page, _at(2, 3)), isTrue);
    expect(atSectionTop(_page, _at(2, 4)), isFalse, reason: "a grid's second row");
  });

  test('up and down: a grid row, then a shorter last row\'s last card', () {
    expect(_move(_at(2, 1), CardMove.down), _at(2, 5));
    expect(_move(_at(2, 5), CardMove.up), _at(2, 1));
    expect(_move(_at(2, 7), CardMove.down), _at(2, 9), reason: 'row 3 has 8 and 9 only');
    expect(entered, isEmpty);
  });

  test('past a section\'s edge: the next section with cards, where the screen says', () {
    expect(_move(_at(0, 3), CardMove.down), _at(2, 2), reason: 'skips the collapsed section');
    expect(entered, [(2, true)]);
    expect(_move(_at(2, 2), CardMove.up), _at(0, 5), reason: '7, clamped to the ribbon');
    expect(entered.last, (0, false));
    expect(_move(_at(2, 9), CardMove.down), isNull, reason: 'the last section');
    expect(_move(_at(0, 1), CardMove.up), isNull, reason: 'the first section');
  });

  group('headers (a page of several sections)', () {
    /// The same page with its headers shown: a ribbon of 6, a collapsed
    /// section, a grid of 10 in 4 columns.
    const page = [
      CardSectionShape.ribbon(6, header: true),
      CardSectionShape.grid(0, 4, header: true),
      CardSectionShape.grid(10, 4, header: true),
    ];
    CardSpot? move(CardSpot from, CardMove m) => moveCardCursor(page, from, m, _entry);
    CardSpot header(int section) => (section: section, index: kHeaderIndex);

    test("up from a top row: its header; up from a header: the section above's cards", () {
      expect(move(_at(0, 3), CardMove.up), header(0), reason: "a ribbon's any card");
      expect(move(_at(2, 1), CardMove.up), header(2));
      expect(move(_at(2, 5), CardMove.up), _at(2, 1), reason: 'not from a lower row');
      expect(move(header(2), CardMove.up), header(1), reason: 'a collapsed section: its header');
      expect(move(header(1), CardMove.up), _at(0, 5), reason: "the ribbon's cards (entered at 7, clamped)");
      expect(move(header(0), CardMove.up), isNull, reason: 'the first section');
    });

    test("down from a last row: the next section's header; down from a header: its cards", () {
      expect(move(_at(0, 2), CardMove.down), header(1));
      expect(move(header(1), CardMove.down), header(2), reason: 'collapsed: on to the next header');
      expect(move(header(2), CardMove.down), _at(2, 2), reason: 'into its cards, where the screen says');
      expect(entered.last, (2, true));
      expect(move(_at(2, 9), CardMove.down), isNull, reason: 'the last section');
    });

    test('a header: no left or right (See All is the view\'s); a row start (Left leaves it on TV)', () {
      expect(move(header(2), CardMove.left), isNull);
      expect(move(header(2), CardMove.right), isNull);
      expect(atRowStart(page, header(2)), isTrue);
      expect(atSectionTop(page, header(2)), isFalse);
      expect(isHeaderSpot(header(0)), isTrue);
      expect(isHeaderSpot(_at(0, 0)), isFalse);
    });
  });
}
