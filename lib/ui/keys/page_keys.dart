// A page's own keys: plain letters (and Enter) for its actions, and the
// keys that scroll it: arrows by a line, Page Up / Down by a page, Home /
// End to its ends. The page takes the keyboard when it opens.
//
// port: ui/views/feed_detail.py and local_detail.py (keyPressEvent: R /
//       Enter, D; "Arrows: Scroll details", which QScrollArea does).
//       Page Up / Down and Home / End are what any scrolling page does.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' show AppBar;
import 'package:flutter/widgets.dart';

import 'tv_focus.dart';

/// Flutter's own scroll steps (ScrollAction): a line, a page as a share of
/// the view, and the scroll's duration.
const double kScrollLineStep = 50;
const double kScrollPageShare = 0.8;
const Duration kScrollKeyDuration = Duration(milliseconds: 100);

class PageKeys extends StatefulWidget {
  /// Plain keys (no Ctrl, Alt or Shift) and what they do; a null action
  /// lets the key go on, as when the page's button for it is off.
  final Map<LogicalKeyboardKey, VoidCallback?> keys;

  /// What the scrolling keys move.
  final ScrollController scroll;

  /// TV mode: the page starts on its first control below its header (once
  /// there is one), and the arrows move between controls ([handleTvPageKey]).
  final bool tv;

  /// TV: false while the page is still loading what decides its first
  /// control (a book's Read, live only once its full record says it
  /// streams): the focus waits on the page until then.
  final bool ready;

  final Widget child;

  const PageKeys(
      {super.key, this.keys = const {}, required this.scroll, this.tv = false, this.ready = true, required this.child});

  @override
  State<PageKeys> createState() => _PageKeysState();
}

class _PageKeysState extends State<PageKeys> {
  final FocusNode _node = FocusNode(debugLabel: 'page keys');

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  /// TV: the page's first control below the header has taken the focus:
  /// from then on the focus is the user's (or the rail's, or a page
  /// pushed over this one: the reader).
  bool _tvStarted = false;

  /// TV: once, while this is the top page, its first control below the
  /// header takes the focus; with none yet (still loading), the page, and
  /// the next build tries again.
  void _tvStart() {
    if (!mounted || _tvStarted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final first = widget.ready ? tvFirstControl(_node) : null;
    (first ?? _node).requestFocus();
    _tvStarted = first != null;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tv) WidgetsBinding.instance.addPostFrameCallback((_) => _tvStart());
    return Focus(
      focusNode: _node,
      autofocus: !widget.tv,
      // TV: not a place the arrows move to (it spans the page).
      skipTraversal: widget.tv,
      onKeyEvent: (_, event) {
        if (widget.tv) {
          final tv = handleTvPageKey(event, _node, widget.scroll, onLeftEdge: () => TvNav.maybeOf(context)?.toRail());
          if (tv != null) return tv;
        }
        return handlePageKey(event, widget.keys, widget.scroll);
      },
      child: widget.child,
    );
  }
}

/// TV: where a page's focus starts: the first control within it (the
/// detail page's actions, below links that read first, such as a
/// publisher's). A page without one starts on its first control.
class TvStart extends StatelessWidget {
  final Widget child;

  const TvStart({super.key, required this.child});

  @override
  Widget build(BuildContext context) => child;
}

/// TV: the first control (in reading order) under [page], leaving out its
/// header's (an AppBar's): the page's main button. Within a [TvStart],
/// when the page has one.
FocusNode? tvFirstControl(FocusNode page) {
  var controls = [
    for (final n in page.traversalDescendants)
      if (n.context?.findAncestorWidgetOfExactType<AppBar>() == null) n,
  ];
  final marked = [
    for (final n in controls)
      if (n.context?.findAncestorWidgetOfExactType<TvStart>() != null) n,
  ];
  if (marked.isNotEmpty) controls = marked;
  if (controls.isEmpty) return null;
  int byReading(FocusNode a, FocusNode b) {
    final dy = a.rect.top.compareTo(b.rect.top);
    return dy != 0 ? dy : a.rect.left.compareTo(b.rect.left);
  }

  return controls.reduce((a, b) => byReading(a, b) <= 0 ? a : b);
}

/// TV: from a control on [page], an arrow moves to the next control that
/// way (Down from the header: the first control); with none, Up and Down scroll the page (text below the last
/// control can still be read) and Left is [onLeftEdge]'s (the rail). From
/// the page itself (no control yet), the arrows scroll as on a keyboard.
/// Select on a control is the control's (the page's own keys wait for the
/// page itself). Null for other keys.
KeyEventResult? handleTvPageKey(KeyEvent event, FocusNode page, ScrollController scroll, {VoidCallback? onLeftEdge}) {
  final dir = switch (event.logicalKey) {
    LogicalKeyboardKey.arrowUp => TraversalDirection.up,
    LogicalKeyboardKey.arrowDown => TraversalDirection.down,
    LogicalKeyboardKey.arrowLeft => TraversalDirection.left,
    LogicalKeyboardKey.arrowRight => TraversalDirection.right,
    _ => null,
  };
  final focused = FocusManager.instance.primaryFocus;
  if (focused == null || focused == page) return null;
  if (kTvActivateKeys.contains(event.logicalKey)) return KeyEventResult.ignored;
  if (dir == null) return null;
  if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.handled;
  // Down from the header: to the page's first control (its main button),
  // not to whatever lines up under the header's button.
  final first = dir == TraversalDirection.down && focused.context?.findAncestorWidgetOfExactType<AppBar>() != null
      ? tvFirstControl(page)
      : null;
  if (first != null) {
    first.requestFocus();
    // Directional focus remembers its moves to undo them (Up then Down);
    // this one it didn't make.
    final scope = first.nearestScope;
    final policy = first.context == null ? null : FocusTraversalGroup.maybeOf(first.context!);
    if (scope != null && policy is DirectionalFocusTraversalPolicyMixin) policy.invalidateScopeData(scope);
    return KeyEventResult.handled;
  }
  if (focused.focusInDirection(dir)) return KeyEventResult.handled;
  if (dir == TraversalDirection.left) {
    onLeftEdge?.call();
    return KeyEventResult.handled;
  }
  if (dir == TraversalDirection.right) return KeyEventResult.handled;
  return null; // Up / Down: the page scrolls.
}

KeyEventResult handlePageKey(KeyEvent event, Map<LogicalKeyboardKey, VoidCallback?> keys, ScrollController scroll) {
  if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
  final hw = HardwareKeyboard.instance;
  if (hw.isControlPressed || hw.isAltPressed || hw.isShiftPressed || hw.isMetaPressed) return KeyEventResult.ignored;
  final key = event.logicalKey;
  final action = keys[key];
  if (action != null) {
    // A held letter does it once.
    if (event is KeyDownEvent) action();
    return KeyEventResult.handled;
  }
  if (!scroll.hasClients) return KeyEventResult.ignored;
  final pos = scroll.position;
  final page = pos.viewportDimension * kScrollPageShare;
  final double? to = switch (key) {
    LogicalKeyboardKey.arrowDown => pos.pixels + kScrollLineStep,
    LogicalKeyboardKey.arrowUp => pos.pixels - kScrollLineStep,
    LogicalKeyboardKey.pageDown => pos.pixels + page,
    LogicalKeyboardKey.pageUp => pos.pixels - page,
    LogicalKeyboardKey.home => pos.minScrollExtent,
    LogicalKeyboardKey.end => pos.maxScrollExtent,
    _ => null,
  };
  if (to == null) return KeyEventResult.ignored;
  scroll.animateTo(to.clamp(pos.minScrollExtent, pos.maxScrollExtent),
      duration: kScrollKeyDuration, curve: Curves.easeInOut);
  return KeyEventResult.handled;
}
