// Ctrl + / - / 0: the UI scale, from anywhere in the app (the reader
// included), saved at once; and the rebuild every widget needs when the
// scale changes, since widgets read it (UIConstants.s) as they build.
//
// port: ui/app_layout.py (eventFilter scaling shortcuts, _change_scale,
//       _reset_scale, _apply_theme)

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/ui_scale.dart';
import '../../data/providers.dart';

class UiScaleIntent extends Intent {
  /// 1 larger, -1 smaller, 0 reset.
  final int direction;
  const UiScaleIntent(this.direction);
}

/// Python: Key_Plus or Key_Equal, Key_Minus, Key_0 with Ctrl.
const Map<ShortcutActivator, Intent> kUiScaleShortcuts = {
  SingleActivator(LogicalKeyboardKey.equal, control: true): UiScaleIntent(1),
  SingleActivator(LogicalKeyboardKey.equal, control: true, shift: true): UiScaleIntent(1),
  SingleActivator(LogicalKeyboardKey.add, control: true): UiScaleIntent(1),
  SingleActivator(LogicalKeyboardKey.numpadAdd, control: true): UiScaleIntent(1),
  SingleActivator(LogicalKeyboardKey.minus, control: true): UiScaleIntent(-1),
  SingleActivator(LogicalKeyboardKey.numpadSubtract, control: true): UiScaleIntent(-1),
  SingleActivator(LogicalKeyboardKey.digit0, control: true): UiScaleIntent(0),
  SingleActivator(LogicalKeyboardKey.numpad0, control: true): UiScaleIntent(0),
};

/// Wraps the app's navigator (MaterialApp.builder): the scaling keys, and
/// a rebuild of everything beneath when the scale changes.
class UiScaleKeys extends ConsumerStatefulWidget {
  /// The scale drawn at (UIConstants' factor): a change rebuilds all.
  final double scale;
  final Widget child;
  const UiScaleKeys({super.key, required this.scale, required this.child});

  @override
  ConsumerState<UiScaleKeys> createState() => _UiScaleKeysState();
}

class _UiScaleKeysState extends ConsumerState<UiScaleKeys> {
  void _scale(int direction) {
    final settings = ref.read(settingsProvider.notifier);
    final current = ref.read(settingsProvider).uiScale;
    settings.setUiScale(direction == 0 ? kUiScaleDefault : stepUiScale(current, direction));
  }

  /// Every widget beneath rebuilds, so all read the new scale (state kept).
  void _rebuildAll() {
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  @override
  void didUpdateWidget(UiScaleKeys old) {
    super.didUpdateWidget(old);
    if (old.scale != widget.scale) _rebuildAll();
  }

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: kUiScaleShortcuts,
      child: Actions(
        actions: {UiScaleIntent: CallbackAction<UiScaleIntent>(onInvoke: (i) => _scale(i.direction))},
        child: widget.child,
      ),
    );
  }
}
