// The keyboard cursor on screen: which card it is on, the cards built
// (each registers through a CardCursorTarget), where a move lands, and
// keeping that card in view. The moves themselves are core's.
//
// port: ui/components/keyboard_nav.py (KeyboardBrowserNavigator: seeding
//       from the visible cards, re-seeding when the cursor's card has
//       scrolled away, the nearest card when changing section, _set_current)

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../core/feed/card_cursor.dart';
import '../../core/feed/card_cursor.dart' as card_cursor show atRowStart, atSectionTop;

/// Python _is_fully_visible_in_view GRACE_MARGIN: a card this far past
/// the viewport's top or bottom still counts as visible when seeding.
const double kCursorSeedGrace = 40;

/// Python _get_current_candidate: the cursor's card may be this far out
/// of view before the next move starts again from the visible cards.
const double kCursorKeepGrace = 100;

/// Frames to wait for a card scrolled towards to be built.
const int kCursorRevealTries = 4;

/// A share of the viewport scrolled towards a card not yet built.
const double kCursorRevealStep = 0.5;

class CardCursorController extends ChangeNotifier {
  /// The scroll view the cards are in.
  final GlobalKey viewportKey = GlobalKey(debugLabel: 'card cursor viewport');

  /// Its scroll position, to scroll towards a card not yet built.
  final ScrollController scroll;

  CardCursorController(this.scroll);

  CardSpot? _spot;
  final Map<CardSpot, BuildContext> _built = {};

  /// The card under the cursor, or null when cursor mode is off.
  CardSpot? get spot => _spot;

  bool get active => _spot != null;

  /// Whether the cards show the cursor: TV mode hides it while the D-pad
  /// is elsewhere (the rail, the header), keeping its place.
  bool get shown => _shown;
  bool _shown = true;
  set shown(bool value) {
    if (value == _shown) return;
    _shown = value;
    notifyListeners();
  }

  /// Where [spot]'s card is on screen (a global rect), when built.
  Rect? rectOf(CardSpot spot) => _rectOf(_built[spot]);

  /// The card or row built at [spot], if it is.
  BuildContext? contextOf(CardSpot spot) => _built[spot];

  /// Leave cursor mode (Esc, a click, the wheel, another key).
  void clear() {
    if (_spot == null) return;
    _spot = null;
    _more = null;
    notifyListeners();
  }

  /// TV: the card Select went down on, and whether it has been held (its
  /// menu shown): a tap acts on release, a hold at once.
  ({CardSpot spot, bool held})? selectPress;

  /// The section headers' menus, by section, as their rows registered
  /// them (TV: a held Select on a header opens its menu).
  final Map<int, VoidCallback> _headerMenus = {};

  void registerHeaderMenu(int section, VoidCallback open) => _headerMenus[section] = open;

  void unregisterHeaderMenu(int section, VoidCallback open) {
    if (_headerMenus[section] == open) _headerMenus.remove(section);
  }

  /// Opens section [section]'s header menu, if it has one.
  void openHeaderMenu(int section) => _headerMenus[section]?.call();

  /// A header's menu is open: its keys pass the cards' on their way up (a
  /// menu's focus hangs under the widget it opened from) and are the
  /// menu's.
  bool headerMenuOpen = false;

  /// The section whose header's See All button has the cursor (Right from
  /// the header), the cursor keeping the header; null elsewhere.
  int? get more => _more;
  int? _more;
  set more(int? section) {
    if (section == _more) return;
    _more = section;
    notifyListeners();
  }

  void _register(CardSpot spot, BuildContext context) => _built[spot] = context;

  void _unregister(CardSpot spot, BuildContext context) {
    if (identical(_built[spot], context)) _built.remove(spot);
  }

  static Rect? _rectOf(BuildContext? context) {
    final box = context?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  /// Ctrl + arrow: the first press starts at the visible card nearest the
  /// move's start (top left, or bottom right for left and up); then
  /// [moveCardCursor] over [sections]. False when it can't go (the page's
  /// edge).
  bool move(CardMove move, List<CardSectionShape> sections) {
    final viewport = _rectOf(viewportKey.currentContext);
    if (viewport == null) return false;
    final from = _spot;
    final fromRect = from == null ? null : _rectOf(_built[from]);
    // From a header: as from its start (its first card below).
    final fromPoint = fromRect == null ? null : (from != null && isHeaderSpot(from) ? fromRect.centerLeft : fromRect.center);
    final CardSpot? next;
    if (from == null || fromRect == null || !viewport.inflate(kCursorKeepGrace).contains(fromRect.topLeft)) {
      next = _seed(move, viewport);
    } else {
      next = moveCardCursor(sections, from, move, (section, {required down}) => _nearest(section, fromPoint!, down, sections));
    }
    if (next == null) return false;
    _spot = next;
    _more = null;
    notifyListeners();
    // Up (or Left) onto a section's top row: its header shows too (the
    // card alone, scrolled to the top, would leave it just off screen).
    final backwards = move == CardMove.up || move == CardMove.left;
    _reveal(next, move, kCursorRevealTries,
        header: backwards && card_cursor.atSectionTop(sections, next) ? next.section : null);
    return true;
  }

  /// The cursor is on a row's first card (a grid's, or a ribbon's first),
  /// or off: Left there leaves the cards in TV mode.
  bool atRowStart(List<CardSectionShape> sections) {
    final spot = _spot;
    return spot == null || card_cursor.atRowStart(sections, spot);
  }

  /// TV mode: the cursor is always on, so it starts on the first card on
  /// screen once there is one (no-op while on or with none built).
  void start() {
    if (_spot != null) return;
    final first = firstVisible();
    if (first == null) return;
    _spot = first;
    notifyListeners();
  }

  /// The first card fully on screen (top left first), if any.
  CardSpot? firstVisible() {
    final viewport = _rectOf(viewportKey.currentContext);
    return viewport == null ? null : _seed(CardMove.right, viewport);
  }

  CardSpot? _seed(CardMove move, Rect viewport) {
    final room = Rect.fromLTRB(viewport.left - 1, viewport.top - kCursorSeedGrace, viewport.right + 1, viewport.bottom + kCursorSeedGrace);
    List<(CardSpot, Rect)> onScreen(bool headers) => [
          for (final e in _built.entries)
            if (isHeaderSpot(e.key) == headers)
              if (_rectOf(e.value) case final r? when room.contains(r.topLeft) && room.contains(r.bottomRight)) (e.key, r),
        ];
    // The cards first; the headers when none shows (all collapsed).
    final cards = onScreen(false);
    final visible = cards.isEmpty ? onScreen(true) : cards;
    if (visible.isEmpty) return null;
    int order((CardSpot, Rect) a, (CardSpot, Rect) b) {
      final byY = a.$2.center.dy.compareTo(b.$2.center.dy);
      return byY != 0 ? byY : a.$2.center.dx.compareTo(b.$2.center.dx);
    }
    visible.sort(order);
    final backwards = move == CardMove.left || move == CardMove.up;
    return (backwards ? visible.last : visible.first).$1;
  }

  /// The built card of [section] nearest [from] across, then down; with
  /// none built, the section's first card (going down) or last (up).
  int _nearest(int section, Offset from, bool down, List<CardSectionShape> sections) {
    (int, double, double)? best;
    for (final e in _built.entries) {
      if (e.key.section != section || isHeaderSpot(e.key)) continue;
      final r = _rectOf(e.value);
      if (r == null) continue;
      final dx = (r.center.dx - from.dx).abs();
      final dy = (r.center.dy - from.dy).abs();
      if (best == null || dx < best.$2 || (dx == best.$2 && dy < best.$3)) best = (e.key.index, dx, dy);
    }
    return best?.$1 ?? (down ? 0 : sections[section].count - 1);
  }

  /// Scroll [spot] into view, towards where [move] went, with section
  /// [header]'s header above it if given (and built); a card not built yet
  /// is scrolled towards first.
  void _reveal(CardSpot spot, CardMove move, int tries, {int? header}) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (_spot != spot) return;
      final context = _built[spot];
      final forwards = move == CardMove.down || move == CardMove.right;
      if (context != null && context.mounted) {
        final above = header == null ? null : _built[(section: header, index: kHeaderIndex)];
        if (above != null && above.mounted) {
          Scrollable.ensureVisible(above, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
        }
        // The card too (after its header: the page stays put, being below
        // it): a carousel scrolls back to it, else Left goes on from a card
        // off screen (under the rail) and never reaches the first.
        Scrollable.ensureVisible(
          context,
          alignmentPolicy: forwards ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
        return;
      }
      if (tries == 0 || !scroll.hasClients) return;
      final p = scroll.position;
      final step = p.viewportDimension * kCursorRevealStep * (forwards ? 1 : -1);
      scroll.jumpTo((p.pixels + step).clamp(p.minScrollExtent, p.maxScrollExtent));
      _reveal(spot, move, tries - 1, header: header);
    });
  }
}

/// A card the cursor can be on, or a section's header (its spot's index
/// [kHeaderIndex]): registers while built, and builds with whether the
/// cursor is on it.
class CardCursorTarget extends StatefulWidget {
  final CardCursorController cursor;
  final CardSpot spot;
  final Widget Function(BuildContext context, bool atCursor) builder;

  const CardCursorTarget({super.key, required this.cursor, required this.spot, required this.builder});

  @override
  State<CardCursorTarget> createState() => _CardCursorTargetState();
}

class _CardCursorTargetState extends State<CardCursorTarget> {
  @override
  void initState() {
    super.initState();
    widget.cursor._register(widget.spot, context);
  }

  @override
  void didUpdateWidget(CardCursorTarget old) {
    super.didUpdateWidget(old);
    if (old.spot != widget.spot || old.cursor != widget.cursor) {
      old.cursor._unregister(old.spot, context);
      widget.cursor._register(widget.spot, context);
    }
  }

  @override
  void dispose() {
    widget.cursor._unregister(widget.spot, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.cursor,
        builder: (context, _) => widget.builder(
            context, widget.cursor.shown && widget.cursor.more == null && widget.cursor.spot == widget.spot),
      );
}
