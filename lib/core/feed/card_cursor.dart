// The keyboard cursor's moves across a page's card sections (grids and
// ribbons), by index: Ctrl + arrows. Where it lands in another section is
// a matter of the screen (the card nearest the cursor), so the caller
// gives that.
//
// port: ui/components/keyboard_nav.py (KeyboardBrowserNavigator:
//       _move_horizontal, _move_vertical, _move_vertical_within_view)

/// A Ctrl + arrow.
enum CardMove { left, right, up, down }

/// A card: its section on the page and its place in it.
typedef CardSpot = ({int section, int index});

/// A section as the cursor sees it: its card count (0 when collapsed or
/// empty) and, for a grid, its columns (a ribbon has none).
class CardSectionShape {
  final int count;
  final int? columns;
  const CardSectionShape.grid(this.count, int this.columns);
  const CardSectionShape.ribbon(this.count) : columns = null;
  bool get isRibbon => columns == null;
}

/// Where [move] takes the cursor from [from], or null when it can't go
/// (the page's edge).
///
/// Left and right stay in the section: a ribbon's neighbour, or a grid's
/// next card in reading order (on from a row's end to the next row, as
/// Python's model-neighbour fallback). Up and down move a grid row, onto
/// a shorter last row's last card; past the section's edge they go to the
/// next section with cards, where [entry] picks the card (Python: the one
/// nearest the cursor across, then down).
CardSpot? moveCardCursor(
  List<CardSectionShape> sections,
  CardSpot from,
  CardMove move,
  int Function(int section, {required bool down}) entry,
) {
  if (from.section < 0 || from.section >= sections.length) return null;
  final shape = sections[from.section];
  switch (move) {
    case CardMove.left:
    case CardMove.right:
      final i = from.index + (move == CardMove.right ? 1 : -1);
      return i >= 0 && i < shape.count ? (section: from.section, index: i) : null;
    case CardMove.up:
    case CardMove.down:
      final down = move == CardMove.down;
      final columns = shape.columns;
      if (columns != null) {
        final i = from.index + (down ? columns : -columns);
        if (i >= 0 && i < shape.count) return (section: from.section, index: i);
        // A shorter last row: its last card.
        final lastRow = (shape.count - 1) ~/ columns;
        if (down && from.index ~/ columns < lastRow) return (section: from.section, index: shape.count - 1);
      }
      for (var s = from.section + (down ? 1 : -1); s >= 0 && s < sections.length; s += down ? 1 : -1) {
        final count = sections[s].count;
        if (count == 0) continue;
        return (section: s, index: entry(s, down: down).clamp(0, count - 1));
      }
      return null;
  }
}
