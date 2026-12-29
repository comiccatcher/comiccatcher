// Page pairing for spread (two-page) layout and the matching navigation.
//
// design: spread_offset_notes.md (cover-alone preference + per-session
//         offset swap). New in v2: Python always pairs 0-1, 2-3, ...
// port: ui/base_reader.py (_effective_layout, _prev/_next steps, counter text)
//
// Deliberate differences from the notes' sketch, which keeps the raw index
// and pairs only from "correct parity" positions:
// - Any page index maps to the spread containing it, so jumping to any page
//   (slider, resume, offset swap) shows a correct pair, never a lone page
//   in the middle of the book.
// - Navigation moves spread to spread and reports the book boundary when the
//   current spread holds the last page. (Python steps +2 and clamps, which
//   on an even page count shows the last page alone after its spread.)

/// Python `PageLayout`.
enum PageLayout {
  single('single'),
  spread('double'), // Python DOUBLE
  auto('auto'),
  continuous('continuous');

  /// The saved value (Python config reader_layout).
  final String value;
  const PageLayout(this.value);

  /// Layout cycle used by the layout button/key (continuous is a flow).
  static const List<PageLayout> cycle = [single, spread, auto];

  /// Python PageLayout(value); unknown values read as single.
  static PageLayout parse(String? value) =>
      PageLayout.values.firstWhere((l) => l.value == value, orElse: () => PageLayout.single);

  PageLayout get nextInCycle => cycle[(cycle.indexOf(this) + 1) % cycle.length];
}

/// Auto picks spreads when the viewport is wider than it is tall.
PageLayout effectiveLayout(PageLayout layout, double viewportWidth, double viewportHeight) {
  if (layout != PageLayout.auto) return layout;
  return viewportWidth > viewportHeight ? PageLayout.spread : PageLayout.single;
}

/// The page(s) shown together: [first] and optionally [second].
class Spread {
  final int first;
  final int? second;
  const Spread(this.first, [this.second]);

  /// The pages in reading order.
  List<int> get pages => [first, if (second != null) second!];

  int get last => second ?? first;

  @override
  bool operator ==(Object other) => other is Spread && other.first == first && other.second == second;

  @override
  int get hashCode => Object.hash(first, second);

  @override
  String toString() => 'Spread(${pages.join(', ')})';
}

/// Maps pages to the spreads that show them.
class SpreadPairing {
  final int total;

  /// Whether pages are paired at all (effective layout is double).
  final bool paired;

  /// Preference: the first page is a cover shown alone.
  final bool firstPageIsCover;

  /// Session toggle: flips the pairing phase (e.g. after stripped ads).
  final bool offsetSwapped;

  const SpreadPairing({
    required this.total,
    required this.paired,
    this.firstPageIsCover = true,
    this.offsetSwapped = false,
  });

  /// Odd pairing (0 | 1-2 | 3-4 ...) vs even pairing (0-1 | 2-3 ...).
  bool get coverAlone => firstPageIsCover != offsetSwapped;

  int _clamp(int index) => index < 0 ? 0 : (index >= total ? total - 1 : index);

  /// First page of the spread containing [index].
  int spreadStart(int index) {
    final i = _clamp(index);
    if (!paired) return i;
    if (coverAlone) return (i == 0 || i.isOdd) ? i : i - 1;
    return i.isEven ? i : i - 1;
  }

  /// The spread containing [index].
  Spread spreadAt(int index) {
    final start = spreadStart(index);
    if (!paired || (coverAlone && start == 0) || start + 1 >= total) return Spread(start);
    return Spread(start, start + 1);
  }

  /// Index to show after the spread containing [index], or null at the end
  /// of the book.
  int? next(int index) {
    if (total == 0) return null;
    final after = spreadAt(index).last + 1;
    return after < total ? after : null;
  }

  /// Index of the spread before the one containing [index], or null at the
  /// start of the book.
  int? prev(int index) {
    if (total == 0) return null;
    final start = spreadStart(index);
    return start > 0 ? spreadStart(start - 1) : null;
  }

  /// Counter text, e.g. "3–4 / 24" or "1 / 24".
  /// The widest [counter] this book can show (its last page, paired when
  /// pages pair), to size the counter's slot by.
  String get widestCounter => paired ? '$total–$total / $total' : '$total / $total';

  String counter(int index) {
    final s = spreadAt(index);
    final desc = s.second != null ? '${s.first + 1}–${s.second! + 1}' : '${s.first + 1}';
    return '$desc / $total';
  }
}

/// The pairing in effect for [layout] on a screen of this size.
SpreadPairing pairingFor({
  required PageLayout layout,
  required double viewportWidth,
  required double viewportHeight,
  required int total,
  bool firstPageIsCover = true,
  bool offsetSwapped = false,
}) =>
    SpreadPairing(
      total: total,
      paired: effectiveLayout(layout, viewportWidth, viewportHeight) == PageLayout.spread,
      firstPageIsCover: firstPageIsCover,
      offsetSwapped: offsetSwapped,
    );

/// A page's natural size.
typedef PageDims = ({double width, double height});

/// A spread laid out as one picture of [width] x [height]: each page's
/// left edge and width within it, in the spread's reading order (every
/// page is [height] tall).
typedef SpreadLayout = ({double width, double height, List<double> lefts, List<double> widths});

/// Python _compose_spread, with both pages scaled to the taller page's
/// height (so a page scanned at another resolution does not look bigger)
/// and placed side by side with no gap. Right-to-left, the first page is on
/// the right, as in a printed manga.
SpreadLayout layoutSpread(List<PageDims> pages, {bool rtl = false}) {
  if (pages.isEmpty) return (width: 0, height: 0, lefts: const [], widths: const []);
  final height = pages.map((p) => p.height).reduce((a, b) => a > b ? a : b);
  final widths = [for (final p in pages) p.height > 0 ? p.width * height / p.height : p.width];
  final total = widths.fold(0.0, (a, b) => a + b);
  final lefts = <double>[];
  var x = 0.0;
  for (final w in widths) {
    lefts.add(rtl ? total - x - w : x);
    x += w;
  }
  return (width: total, height: height, lefts: lefts, widths: widths);
}
