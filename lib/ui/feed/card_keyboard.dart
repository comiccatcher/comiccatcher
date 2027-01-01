// The keys of a card view (the catalog browser, the library): the
// keyboard cursor (Ctrl + arrows, Enter, Menu / Shift+F10, Space), select
// mode (S, D) and the view keys; a click or wheel leaves cursor mode. The
// keys left over scroll the view.
// Each view gives what these do there.
//
// port: ui/components/keyboard_nav.py (KeyboardBrowserNavigator._handle_key_event),
//       ui/views/base_browser.py (get_help_popover_sections)

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../../core/feed/card_cursor.dart';
import '../components/help_popover.dart';
import 'card_cursor_controller.dart';
import '../keys/page_keys.dart';
import '../keys/tv_focus.dart';

/// A view key's action; [section] is the active one: the cursor's, else
/// the first on screen.
typedef ViewKeyAction = void Function(int? section);

/// What the keys do in a view.
class CardKeyActions {
  /// The sections as the cursor sees them.
  final List<CardSectionShape> Function() shapes;

  /// Enter, Menu / Shift+F10 and Space on the cursor's card.
  final void Function(CardSpot spot) open;
  final void Function(CardSpot spot) menu;
  final void Function(CardSpot spot) toggleSelected;

  /// S; and the bulk keys (D, ...) while select mode is on.
  final bool selecting;
  final VoidCallback toggleSelecting;
  final Map<LogicalKeyboardKey, VoidCallback> bulkKeys;

  /// Plain keys (P, T, Z, \, [ ...), each leaving cursor mode.
  final Map<LogicalKeyboardKey, ViewKeyAction> viewKeys;

  /// The same with Shift held (Shift+Z).
  final Map<LogicalKeyboardKey, ViewKeyAction> shiftViewKeys;

  /// Select (Enter) on a section's header: collapse or expand it.
  final void Function(int section)? toggleSection;

  /// Whether a section's header has a See All button (its full feed),
  /// which Right from the header goes to, and opening it.
  final bool Function(int section)? hasMore;
  final void Function(int section)? openMore;

  const CardKeyActions({
    required this.shapes,
    required this.open,
    required this.menu,
    required this.toggleSelected,
    required this.selecting,
    required this.toggleSelecting,
    required this.bulkKeys,
    this.viewKeys = const {},
    this.shiftViewKeys = const {},
    this.toggleSection,
    this.hasMore,
    this.openMore,
  });
}

/// Takes a view's keys (focused at once) and leaves cursor mode on a
/// click or wheel.
class CardKeyboard extends StatefulWidget {
  final FocusNode focusNode;
  final CardCursorController cursor;
  final CardKeyActions actions;

  /// TV mode (a remote's D-pad): the cursor is always on, starting on the
  /// first card, and moves with the plain arrows; Back (Esc) is the view's.
  /// Left from a row's first card goes to the side rail, Up from the top
  /// row to [header] (a [TvHeader]'s).
  final bool tv;
  final FocusNode? header;
  final Widget child;

  const CardKeyboard(
      {super.key,
      required this.focusNode,
      required this.cursor,
      required this.actions,
      this.tv = false,
      this.header,
      required this.child});

  @override
  State<CardKeyboard> createState() => _CardKeyboardState();
}

class _CardKeyboardState extends State<CardKeyboard> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_showCursor);
    _showCursor();
  }

  @override
  void didUpdateWidget(CardKeyboard old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      old.focusNode.removeListener(_showCursor);
      widget.focusNode.addListener(_showCursor);
    }
    _showCursor();
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_showCursor);
    super.dispose();
  }

  /// TV: the cursor shows only while the D-pad is on the cards.
  void _showCursor() => widget.cursor.shown = !widget.tv || widget.focusNode.hasPrimaryFocus;

  /// TV: the D-pad leaves the cards past their edge ([move] went nowhere).
  void _leave(BuildContext context, CardMove move) {
    final header = widget.header;
    if (move == CardMove.left) {
      TvNav.maybeOf(context)?.toRail();
    } else if (move == CardMove.up && header != null) {
      TvHeader.enter(header);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Cards may be built in a later frame (a page still loading): each
    // rebuild of the view tries again.
    final CardKeyboard(:focusNode, :cursor, :actions, :tv, :child) = widget;
    if (tv && !cursor.active) WidgetsBinding.instance.addPostFrameCallback((_) => cursor.start());
    return Focus(
        focusNode: focusNode,
        autofocus: true,
        // Keys the cards leave scroll the view (plain arrows, Page Up /
        // Down, Home / End: what its scroll area did in Python).
        onKeyEvent: (_, event) =>
            switch (handleCardKey(event, cursor, actions, tv: tv, onEdge: (move) => _leave(context, move))) {
          KeyEventResult.ignored => handlePageKey(event, const {}, cursor.scroll),
          final handled => handled,
        },
        child: Listener(
          onPointerDown: (_) => cursor.clear(),
          onPointerSignal: (_) => cursor.clear(),
          child: child,
        ),
      );
  }
}

/// Python _handle_key_event: Ctrl + arrows move the cursor; the view keys,
/// S and (in select mode) the bulk keys act, leaving cursor mode; on the cursor's card Enter opens,
/// Menu or Shift+F10 shows its menu and Space selects; Esc leaves cursor
/// mode (then the view's own Esc: select mode, back); any other key
/// leaves it too. In TV mode ([tv]) the plain arrows move the cursor too,
/// and it stays on: Esc goes straight to the view's own (back); a move
/// past the cards' edge, or Left from a row's first card, is [onEdge]'s.
KeyEventResult handleCardKey(KeyEvent event, CardCursorController cursor, CardKeyActions a,
    {bool tv = false, ValueChanged<CardMove>? onEdge}) {
  if (cursor.headerMenuOpen) return KeyEventResult.ignored;
  final key = event.logicalKey;
  // TV: Select on a card, tapped (on release: open it, or mark it in
  // select mode) or held (its menu: the quick details; a remote has no
  // menu key). On a header: tapped, it collapses or expands its section;
  // held, its menu.
  if (tv && kTvActivateKeys.contains(key) && cursor.more == null) {
    if (cursor.spot case final spot?) {
      final press = cursor.selectPress;
      switch (event) {
        case KeyDownEvent():
          cursor.selectPress = (spot: spot, held: false);
        case KeyRepeatEvent():
          if (press != null && press.spot == spot && !press.held) {
            cursor.selectPress = (spot: spot, held: true);
            isHeaderSpot(spot) ? cursor.openHeaderMenu(spot.section) : a.menu(spot);
          }
        case KeyUpEvent():
          cursor.selectPress = null;
          if (press != null && press.spot == spot && !press.held) {
            if (isHeaderSpot(spot)) {
              a.toggleSection?.call(spot.section);
            } else {
              a.selecting ? a.toggleSelected(spot) : a.open(spot);
            }
          }
      }
      return KeyEventResult.handled;
    }
  }
  if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
  final keys = HardwareKeyboard.instance;
  final move = _kCursorMoves[key];
  final moving = move != null && (keys.isControlPressed || tv) && !keys.isShiftPressed && !keys.isAltPressed;
  final more = cursor.more;
  final at = cursor.spot;
  if (more != null) {
    // On a header's See All: Select opens it; Left (and a TV's Back) go
    // back to the header; Up and Down go on as from the header.
    if (kTvActivateKeys.contains(key)) {
      if (event is KeyDownEvent) a.openMore?.call(more);
      return KeyEventResult.handled;
    }
    if ((moving && move != CardMove.up && move != CardMove.down) || (tv && key == LogicalKeyboardKey.escape)) {
      if (move != CardMove.right) cursor.more = null;
      return KeyEventResult.handled;
    }
    if (moving) cursor.more = null;
  } else if (moving && move == CardMove.right && at != null && isHeaderSpot(at) && (a.hasMore?.call(at.section) ?? false)) {
    cursor.more = at.section;
    return KeyEventResult.handled;
  }
  if (moving) {
    final shapes = a.shapes();
    final leftOut = tv && move == CardMove.left && cursor.atRowStart(shapes);
    if (leftOut || (!cursor.move(move, shapes) && tv)) onEdge?.call(move);
    return KeyEventResult.handled;
  }
  final noOthers = !keys.isControlPressed && !keys.isAltPressed && !keys.isMetaPressed;
  final plain = noOthers && !keys.isShiftPressed;
  if (noOthers && keys.isShiftPressed) {
    final act = a.shiftViewKeys[key];
    if (act != null) {
      final section = (cursor.spot ?? cursor.firstVisible())?.section;
      cursor.clear();
      act(section);
      return KeyEventResult.handled;
    }
  }
  if (plain) {
    final act = a.viewKeys[key];
    if (act != null) {
      final section = (cursor.spot ?? cursor.firstVisible())?.section;
      cursor.clear();
      act(section);
      return KeyEventResult.handled;
    }
    final bulk = a.selecting ? a.bulkKeys[key] : null;
    if (key == LogicalKeyboardKey.keyS || bulk != null) {
      cursor.clear();
      (bulk ?? a.toggleSelecting)();
      return KeyEventResult.handled;
    }
  }
  final spot = cursor.spot;
  if (spot == null || _kModifierKeys.contains(key)) return KeyEventResult.ignored;
  // On a header: Select (Enter) collapses or expands its section; Space
  // and the menu keys do nothing there.
  if (isHeaderSpot(spot) &&
      (kTvActivateKeys.contains(key) ||
          key == LogicalKeyboardKey.space ||
          key == LogicalKeyboardKey.contextMenu ||
          (key == LogicalKeyboardKey.f10 && keys.isShiftPressed))) {
    if (event is KeyDownEvent && kTvActivateKeys.contains(key)) a.toggleSection?.call(spot.section);
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.space) {
    a.toggleSelected(spot);
    return KeyEventResult.handled;
  }
  // Enter (TV's Select is above).
  if (kTvActivateKeys.contains(key)) {
    a.open(spot);
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.contextMenu || (key == LogicalKeyboardKey.f10 && keys.isShiftPressed)) {
    a.menu(spot);
    return KeyEventResult.handled;
  }
  if (tv) return KeyEventResult.ignored;
  cursor.clear();
  return key == LogicalKeyboardKey.escape ? KeyEventResult.handled : KeyEventResult.ignored;
}

final Map<LogicalKeyboardKey, CardMove> _kCursorMoves = {
  LogicalKeyboardKey.arrowLeft: CardMove.left,
  LogicalKeyboardKey.arrowRight: CardMove.right,
  LogicalKeyboardKey.arrowUp: CardMove.up,
  LogicalKeyboardKey.arrowDown: CardMove.down,
};

/// Keys that alone leave the cursor where it is.
final Set<LogicalKeyboardKey> _kModifierKeys = {
  LogicalKeyboardKey.controlLeft,
  LogicalKeyboardKey.controlRight,
  LogicalKeyboardKey.shiftLeft,
  LogicalKeyboardKey.shiftRight,
  LogicalKeyboardKey.altLeft,
  LogicalKeyboardKey.altRight,
  LogicalKeyboardKey.metaLeft,
  LogicalKeyboardKey.metaRight,
};

/// Python get_help_popover_sections: the cursor's keys and the view keys.
/// [layout]: what P does here; [bulk]: what D does; [followLink]: whether
/// ] does anything; [extra]: the view's own keys.
List<HelpSection> cardKeysHelp(
  AppLocalizations l, {
  required String layout,
  required String bulk,
  bool followLink = true,
  List<HelpRow> extra = const [],
}) =>
    [
      (
        l.helpKeyboardCursor,
        [
          (l.keyCtrlArrows, l.helpCursorMove),
          ('Enter', l.helpCursorOpen),
          (l.keyMenu, l.helpCursorMenu),
          (l.keySpace, l.helpCursorSelect),
          (l.keyEscMouseOther, l.helpCursorExit),
        ],
      ),
      (
        l.helpViewControls,
        [
          ('P', layout),
          ('T', l.helpToggleLabels),
          ('Z / Shift+Z', l.helpCardSize),
          ('S', l.helpSelectMode),
          ('D', bulk),
          ('\\', l.helpToggleSections),
          ('[', l.helpToggleSection),
          if (followLink) (']', l.helpFollowLink),
          ...extra,
        ],
      ),
    ];
