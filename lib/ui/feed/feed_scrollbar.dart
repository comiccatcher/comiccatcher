// A draggable scrollbar that says when its thumb is held, so the browser
// can pause page fetching during a drag and fetch where it is released.
//
// port: ui/views/scrolled_feed_view.py (fetches suppressed while the
//       scrollbar slider is down, issued on sliderReleased)

import 'package:material_ui/material_ui.dart';

import '../style/ui_constants.dart';

/// Thumb thickness and minimum length (logical px, before UI scale).
const double kFeedScrollbarThickness = 8;
const double kFeedScrollbarMinThumb = 48;

class FeedScrollbar extends RawScrollbar {
  /// Called with true when the thumb is pressed and false when released.
  final ValueChanged<bool> onThumbHeld;

  FeedScrollbar({
    super.key,
    required super.child,
    required ScrollController super.controller,
    required this.onThumbHeld,
    required Color color,
  }) : super(
          interactive: true,
          thumbColor: color,
          thickness: UIConstants.s(kFeedScrollbarThickness),
          minThumbLength: UIConstants.s(kFeedScrollbarMinThumb),
          radius: Radius.circular(UIConstants.s(kFeedScrollbarThickness / 2)),
        );

  @override
  RawScrollbarState<FeedScrollbar> createState() => _FeedScrollbarState();
}

class _FeedScrollbarState extends RawScrollbarState<FeedScrollbar> {
  bool _held = false;

  void _setHeld(bool held) {
    if (held == _held) return;
    _held = held;
    widget.onThumbHeld(held);
  }

  @override
  void handleThumbPress() {
    super.handleThumbPress();
    _setHeld(true);
  }

  @override
  void handleThumbPressEnd(Offset localPosition, Velocity velocity) {
    super.handleThumbPressEnd(localPosition, velocity);
    _setHeld(false);
  }

  @override
  void dispose() {
    _setHeld(false);
    super.dispose();
  }
}
