// A page's own keys: plain letters (and Enter) for its actions, and the
// keys that scroll it: arrows by a line, Page Up / Down by a page, Home /
// End to its ends. The page takes the keyboard when it opens.
//
// port: ui/views/feed_detail.py and local_detail.py (keyPressEvent: R /
//       Enter, D; "Arrows: Scroll details", which QScrollArea does).
//       Page Up / Down and Home / End are what any scrolling page does.

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Flutter's own scroll steps (ScrollAction): a line, a page as a share of
/// the view, and the scroll's duration.
const double kScrollLineStep = 50;
const double kScrollPageShare = 0.8;
const Duration kScrollKeyDuration = Duration(milliseconds: 100);

class PageKeys extends StatelessWidget {
  /// Plain keys (no Ctrl, Alt or Shift) and what they do; a null action
  /// lets the key go on, as when the page's button for it is off.
  final Map<LogicalKeyboardKey, VoidCallback?> keys;

  /// What the scrolling keys move.
  final ScrollController scroll;

  final Widget child;

  const PageKeys({super.key, this.keys = const {}, required this.scroll, required this.child});

  @override
  Widget build(BuildContext context) => Focus(
        autofocus: true,
        onKeyEvent: (_, event) => handlePageKey(event, keys, scroll),
        child: child,
      );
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
