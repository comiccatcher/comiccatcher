// Keyboard input for the reader: a table from keys to ReaderActions (the
// Python reader's keys), so bindings can later be user-configurable without
// touching the reader. Held keys repeat, as with Qt's auto-repeat.
//
// port: ui/base_reader.py (keyPressEvent)

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/reader/reader_behavior.dart';
import '../reader_controller.dart';
import '../../keys/tv_focus.dart';

/// Python keyPressEvent bindings, plus O (spread_offset_notes.md).
final Map<ShortcutActivator, ReaderAction> kReaderKeyBindings = {
  const SingleActivator(LogicalKeyboardKey.arrowRight): ReaderAction.panRight,
  const SingleActivator(LogicalKeyboardKey.arrowLeft): ReaderAction.panLeft,
  const SingleActivator(LogicalKeyboardKey.arrowDown): ReaderAction.panDown,
  const SingleActivator(LogicalKeyboardKey.arrowUp): ReaderAction.panUp,
  const SingleActivator(LogicalKeyboardKey.pageDown): ReaderAction.pageDown,
  const SingleActivator(LogicalKeyboardKey.pageUp): ReaderAction.pageUp,
  const SingleActivator(LogicalKeyboardKey.space): ReaderAction.stepForward,
  const SingleActivator(LogicalKeyboardKey.space, shift: true): ReaderAction.stepBack,
  // Plus is Shift+= on most layouts; Python accepts both.
  const SingleActivator(LogicalKeyboardKey.equal): ReaderAction.zoomIn,
  const SingleActivator(LogicalKeyboardKey.equal, shift: true): ReaderAction.zoomIn,
  const SingleActivator(LogicalKeyboardKey.add): ReaderAction.zoomIn,
  const SingleActivator(LogicalKeyboardKey.numpadAdd): ReaderAction.zoomIn,
  const SingleActivator(LogicalKeyboardKey.minus): ReaderAction.zoomOut,
  const SingleActivator(LogicalKeyboardKey.numpadSubtract): ReaderAction.zoomOut,
  const SingleActivator(LogicalKeyboardKey.digit0): ReaderAction.fitPage,
  const SingleActivator(LogicalKeyboardKey.numpad0): ReaderAction.fitPage,
  const SingleActivator(LogicalKeyboardKey.keyC): ReaderAction.cycleFit,
  const SingleActivator(LogicalKeyboardKey.enter): ReaderAction.toggleChrome,
  const SingleActivator(LogicalKeyboardKey.numpadEnter): ReaderAction.toggleChrome,
  const SingleActivator(LogicalKeyboardKey.escape): ReaderAction.exit,
  const SingleActivator(LogicalKeyboardKey.home): ReaderAction.firstPage,
  const SingleActivator(LogicalKeyboardKey.end): ReaderAction.lastPage,
  const SingleActivator(LogicalKeyboardKey.keyH): ReaderAction.showHelp,
  const SingleActivator(LogicalKeyboardKey.keyH, control: true): ReaderAction.showHelp,
  const SingleActivator(LogicalKeyboardKey.keyM): ReaderAction.showMenu,
  const SingleActivator(LogicalKeyboardKey.keyF): ReaderAction.toggleFullScreen,
  const SingleActivator(LogicalKeyboardKey.f11): ReaderAction.toggleFullScreen,
  const SingleActivator(LogicalKeyboardKey.keyI): ReaderAction.showInfo,
  const SingleActivator(LogicalKeyboardKey.keyR): ReaderAction.cycleFlow,
  const SingleActivator(LogicalKeyboardKey.keyL): ReaderAction.cycleLayout,
  const SingleActivator(LogicalKeyboardKey.keyO): ReaderAction.swapOffset,
  const SingleActivator(LogicalKeyboardKey.bracketLeft): ReaderAction.bookLeft,
  const SingleActivator(LogicalKeyboardKey.bracketRight): ReaderAction.bookRight,
};

/// TV mode: the remote's Select (Enter on a keyboard or a mapped game
/// controller). Zooming is what a reader does most, so a press steps
/// through the zoom levels (on release); held until it repeats, it shows
/// the overlays instead (settings, the scrubber).
final Set<LogicalKeyboardKey> kTvSelectKeys = kTvActivateKeys;

/// TV mode: the remote's Back (Esc): zoomed, back to fit; else leave.
final Set<LogicalKeyboardKey> kTvBackKeys = {LogicalKeyboardKey.escape, LogicalKeyboardKey.goBack};

class ReaderKeyboardInput extends StatefulWidget {
  final ReaderController controller;
  final FocusNode focusNode;
  final Map<ShortcutActivator, ReaderAction> bindings;

  /// Zoom anchor for zoom keys (the mouse position), if any.
  final Offset? Function() zoomAnchor;

  /// TV mode: Select and Back as above, and a held arrow pans
  /// but never turns the page (on a keyboard it repeats, as Qt's
  /// auto-repeat does).
  final bool tv;
  final Widget child;

  ReaderKeyboardInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.zoomAnchor,
    required this.child,
    this.tv = false,
    Map<ShortcutActivator, ReaderAction>? bindings,
  }) : bindings = bindings ?? kReaderKeyBindings;

  @override
  State<ReaderKeyboardInput> createState() => _ReaderKeyboardInputState();
}

class _ReaderKeyboardInputState extends State<ReaderKeyboardInput> {
  /// TV: Select is down, and whether its hold has already zoomed.
  bool _selectDown = false, _selectHeld = false;

  /// TV: an arrow down with nothing to pan along its way (it acts on
  /// release, or its hold shows the bars), and whether its hold has.
  LogicalKeyboardKey? _arrowDown;
  bool _arrowHeld = false;

  void _perform(ReaderAction action, {bool canTurn = true}) =>
      widget.controller.perform(action, zoomAt: widget.zoomAnchor(), canTurn: canTurn);

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (widget.tv) {
      final tv = _onTvKey(e);
      if (tv != null) return tv;
    }
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    for (final MapEntry(key: activator, value: action) in widget.bindings.entries) {
      if (activator.accepts(e, HardwareKeyboard.instance)) {
        // TV: a repeat (held) pans, but stops at the edge.
        _perform(action, canTurn: !(widget.tv && e is KeyRepeatEvent));
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  /// Select and Back in TV mode; null for any other key.
  KeyEventResult? _onTvKey(KeyEvent e) {
    final key = e.logicalKey;
    if (kTvSelectKeys.contains(key)) {
      switch (e) {
        case KeyDownEvent():
          _selectDown = true;
          _selectHeld = false;
        case KeyRepeatEvent():
          if (_selectDown && !_selectHeld) {
            _selectHeld = true;
            _perform(ReaderAction.toggleChrome);
          }
        case KeyUpEvent():
          if (_selectDown && !_selectHeld && !(widget.controller.onSelect?.call() ?? false)) {
            _perform(ReaderAction.cycleZoom);
          }
          _selectDown = _selectHeld = false;
      }
      return KeyEventResult.handled;
    }
    if (kTvBackKeys.contains(key)) {
      if (e is KeyDownEvent) _perform(ReaderAction.back);
      return KeyEventResult.handled;
    }
    return _onTvArrowHold(e);
  }

  /// An arrow with nothing to pan along its way (Up or Down at fit, Left
  /// or Right in continuous mode: no strip wider than the screen) acts as
  /// Select does: a press does its usual on release (a turn), a hold shows
  /// the bars instead. Null for any other arrow (it pans, or turns, on
  /// the press as before).
  KeyEventResult? _onTvArrowHold(KeyEvent e) {
    final key = e.logicalKey;
    final vertical = key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowDown;
    if (!vertical && key != LogicalKeyboardKey.arrowLeft && key != LogicalKeyboardKey.arrowRight) return null;
    if (key != _arrowDown) {
      final controller = widget.controller;
      final holdable = (vertical || controller.continuous) && !controller.canPan(horizontal: !vertical);
      if (e is! KeyDownEvent || !holdable) return null;
      _arrowDown = key;
      _arrowHeld = false;
      return KeyEventResult.handled;
    }
    switch (e) {
      case KeyRepeatEvent():
        if (!_arrowHeld) {
          _arrowHeld = true;
          _perform(ReaderAction.toggleChrome);
        }
      case KeyUpEvent():
        final pressed = !_arrowHeld;
        _arrowDown = null;
        _arrowHeld = false;
        if (pressed) {
          for (final MapEntry(key: activator, value: action) in widget.bindings.entries) {
            if (activator is SingleActivator && activator.trigger == key && !activator.control && !activator.shift && !activator.alt) {
              _perform(action);
              break;
            }
          }
        }
      default:
        break;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    // TV: the D-pad's moves between the bars' buttons skip the page (it is
    // given focus back when they hide).
    return Focus(
      focusNode: widget.focusNode,
      autofocus: true,
      skipTraversal: widget.tv,
      onKeyEvent: _onKey,
      child: widget.child,
    );
  }
}
