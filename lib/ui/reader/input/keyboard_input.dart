// Keyboard input for the reader: a table from keys to ReaderActions (the
// Python reader's keys), so bindings can later be user-configurable without
// touching the reader. Held keys repeat, as with Qt's auto-repeat.
//
// port: ui/base_reader.py (keyPressEvent)

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/reader/reader_behavior.dart';
import '../reader_controller.dart';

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

class ReaderKeyboardInput extends StatelessWidget {
  final ReaderController controller;
  final FocusNode focusNode;
  final Map<ShortcutActivator, ReaderAction> bindings;

  /// Zoom anchor for zoom keys (the mouse position), if any.
  final Offset? Function() zoomAnchor;
  final Widget child;

  ReaderKeyboardInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.zoomAnchor,
    required this.child,
    Map<ShortcutActivator, ReaderAction>? bindings,
  }) : bindings = bindings ?? kReaderKeyBindings;

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    for (final MapEntry(key: activator, value: action) in bindings.entries) {
      if (activator.accepts(e, HardwareKeyboard.instance)) {
        controller.perform(action, zoomAt: zoomAnchor());
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(focusNode: focusNode, autofocus: true, onKeyEvent: _onKey, child: child);
  }
}
