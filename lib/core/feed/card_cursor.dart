// The keyboard cursor's moves across a page's card sections (grids and
// ribbons), by index: Ctrl + arrows (a TV's D-pad). A section's header is
// a stop too, where it has one: Select there collapses or expands it, and
// a collapsed section is reached by it. Where the cursor lands in another
// section is a matter of the screen (the card nearest the cursor), so the
// caller gives that.
//
// port: ui/components/keyboard_nav.py (KeyboardBrowserNavigator:
//       _move_horizontal, _move_vertical, _move_vertical_within_view)

/// A Ctrl + arrow.
enum CardMove { left, right, up, down }

/// A card: its section on the page and its place in it; or a section's
/// header ([kHeaderIndex]).
typedef CardSpot = ({int section, int index});

/// The index of a section's header, as a [CardSpot].
const int kHeaderIndex = -1;

/// [spot] is a section's header, not a card.
bool isHeaderSpot(CardSpot spot) => spot.index == kHeaderIndex;

/// A section as the cursor sees it: its card count (0 when collapsed or
/// empty), for a grid its columns (a ribbon has none), and whether its
/// header is shown (a stop).
class CardSectionShape {
  final int count;
  final int? columns;
  final bool header;
  const CardSectionShape.grid(this.count, int this.columns, {this.header = false});
  const CardSectionShape.ribbon(this.count, {this.header = false}) : columns = null;
  bool get isRibbon => columns == null;
}

/// [spot] is a row's first card (a grid row's, or a ribbon's first), or a
/// header: Left there leaves the cards in TV mode.
bool atRowStart(List<CardSectionShape> sections, CardSpot spot) {
  if (spot.section < 0 || spot.section >= sections.length || isHeaderSpot(spot)) return true;
  final columns = sections[spot.section].columns;
  return columns == null ? spot.index == 0 : spot.index % columns == 0;
}

/// [spot] is on its section's top row (a ribbon's only row).
bool atSectionTop(List<CardSectionShape> sections, CardSpot spot) {
  if (spot.section < 0 || spot.section >= sections.length || isHeaderSpot(spot)) return false;
  final columns = sections[spot.section].columns;
  return columns == null || spot.index < columns;
}

/// Where [move] takes the cursor from [from], or null when it can't go
/// (the page's edge).
///
/// Left and right stay in the section: a ribbon's neighbour, or a grid's
/// next card in reading order (on from a row's end to the next row, as
/// Python's model-neighbour fallback); not from a header. Up and down move
/// a grid row, onto a shorter last row's last card; past the section's
/// edge they go to the next stop: a header, or a section's cards, where
/// [entry] picks the card (Python: the one nearest the cursor across, then
/// down). Up from a section's top row goes to its header; down from a
/// header into its cards.
CardSpot? moveCardCursor(
  List<CardSectionShape> sections,
  CardSpot from,
  CardMove move,
  int Function(int section, {required bool down}) entry,
) {
  if (from.section < 0 || from.section >= sections.length) return null;
  final shape = sections[from.section];
  CardSpot cards(int s, bool down) => (section: s, index: entry(s, down: down).clamp(0, sections[s].count - 1));
  if (isHeaderSpot(from)) {
    if (move == CardMove.left || move == CardMove.right) return null;
    if (move == CardMove.down && shape.count > 0) return cards(from.section, true);
  } else {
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
        if (!down && shape.header) return (section: from.section, index: kHeaderIndex);
    }
  }
  // On to the next section with a stop: going down its header first, going
  // up its cards first (then its header).
  final down = move == CardMove.down;
  for (var s = from.section + (down ? 1 : -1); s >= 0 && s < sections.length; s += down ? 1 : -1) {
    final next = sections[s];
    if (down && next.header) return (section: s, index: kHeaderIndex);
    if (next.count > 0) return cards(s, down);
    if (next.header) return (section: s, index: kHeaderIndex);
  }
  return null;
}
