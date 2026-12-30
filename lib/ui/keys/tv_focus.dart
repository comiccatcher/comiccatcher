// TV mode's moves between a page, the side rail and the page's header,
// all on a remote's D-pad (arrows, Enter, Esc as Back). The moves are
// explicit, not Flutter's directional focus search: a card grid keeps its
// own cursor rather than focus, so the search can't tell what is left of
// it.

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

/// The keys of a remote's Select: its own, Enter (a keyboard, or Steam
/// Input's mapping) and a game controller's A. Flutter's default shortcuts
/// already make each press a focused button; our own key handlers (grids,
/// lists, the reader) check this set. (Back needs no set: Android makes
/// the remote's Back, and a controller's B, a system back.)
final Set<LogicalKeyboardKey> kTvActivateKeys = {
  LogicalKeyboardKey.select,
  LogicalKeyboardKey.enter,
  LogicalKeyboardKey.numpadEnter,
  LogicalKeyboardKey.gameButtonA,
};

/// TV: the keys whose hold shows the reader's bars: Select, and an arrow
/// with nothing to pan along its way.
final Set<LogicalKeyboardKey> kTvHoldKeys = {
  ...kTvActivateKeys,
  LogicalKeyboardKey.arrowUp,
  LogicalKeyboardKey.arrowDown,
  LogicalKeyboardKey.arrowLeft,
  LogicalKeyboardKey.arrowRight,
};

/// TV: runs [then] once none of [kTvHoldKeys] is down (at once if none
/// is). A held key repeats, and Flutter acts on repeats too: focus moved
/// to a button mid-hold (the reader's bars, shown by the hold) would have
/// the rest of a held Select press it, of a held arrow move between them.
void afterTvHoldReleased(VoidCallback then) {
  bool held() => HardwareKeyboard.instance.logicalKeysPressed.any(kTvHoldKeys.contains);
  if (!held()) return then();
  late bool Function(KeyEvent) handler;
  handler = (e) {
    if (e is KeyUpEvent && !held()) {
      HardwareKeyboard.instance.removeHandler(handler);
      // After the release has gone wherever it goes.
      WidgetsBinding.instance.addPostFrameCallback((_) => then());
      WidgetsBinding.instance.scheduleFrame();
    }
    return false;
  };
  HardwareKeyboard.instance.addHandler(handler);
}

/// TV: Up and Down move the focus on, out of a text field too, which
/// would keep them (to move its cursor between lines: not a remote's
/// job). Pages' own key handlers (the cards, the lists) come first.
/// (Flutter's own ignore a press made in a text field.)
const Map<ShortcutActivator, Intent> kTvUpDownShortcuts = {
  SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(TraversalDirection.up, ignoreTextFields: false),
  SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(TraversalDirection.down, ignoreTextFields: false),
};

/// TV: [builder] drawn as at the cursor while the focus is on a control
/// inside it (a card's own InkWell, which Select presses). For cards
/// outside the grids' cursor (the detail page's carousels).
class TvFocusMark extends StatefulWidget {
  final Widget Function(bool focused) builder;
  const TvFocusMark({super.key, required this.builder});

  @override
  State<TvFocusMark> createState() => _TvFocusMarkState();
}

class _TvFocusMarkState extends State<TvFocusMark> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: widget.builder(_focused),
      );
}

/// The shell's side rail, for a page to hand the D-pad to (Left at its
/// left edge). Above the pages in TV mode only.
class TvNav extends InheritedWidget {
  /// Focus on the rail, on the current section.
  final VoidCallback toRail;

  const TvNav({super.key, required this.toRail, required super.child});

  static TvNav? maybeOf(BuildContext context) => context.getInheritedWidgetOfExactType<TvNav>();

  @override
  bool updateShouldNotify(TvNav oldWidget) => false;
}

/// Where the D-pad starts in a page under [scope] never focused yet: its
/// first control that isn't a header's (the card grid, the catalog list,
/// the first setting). A page's own autofocus doesn't do: a tab not shown
/// can't take focus, so it can't take it at start-up.
FocusNode? tvPageStart(FocusNode scope) {
  final controls = [
    for (final n in scope.traversalDescendants)
      if (n is! FocusScopeNode && n.context?.findAncestorWidgetOfExactType<TvHeader>() == null) n,
  ];
  // The outermost: the page's own keys, not a card's inside them (the
  // list has a node's descendants before it).
  for (final n in controls) {
    if (!n.ancestors.any(controls.contains)) return n;
  }
  return null;
}

/// The focusable controls under [node], left to right.
List<FocusNode> _controls(FocusNode node, Axis axis) {
  final nodes = [
    for (final n in node.traversalDescendants)
      if (n.context != null && n.rect.width > 0) n,
  ];
  nodes.sort((a, b) => axis == Axis.horizontal ? a.rect.left.compareTo(b.rect.left) : a.rect.top.compareTo(b.rect.top));
  return nodes;
}

/// Moves focus [step] along [nodes] from the focused one; false at an end
/// (or with none focused).
bool _step(List<FocusNode> nodes, int step) {
  final at = nodes.indexWhere((n) => n.hasPrimaryFocus);
  final to = at + step;
  if (at < 0 || to < 0 || to >= nodes.length) return false;
  nodes[to].requestFocus();
  return true;
}

/// Activates the focused control (an IconButton's press), as Select does.
void _activateFocused() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context != null) Actions.maybeInvoke(context, const ActivateIntent());
}

/// The side rail's keys (its focused section ringed, as the TV theme rings
/// a focused button: Flutter's rail has no focus mark of its own to
/// speak of): Up / Down move between the sections, Select
/// opens the focused one ([onSelect], which goes into it); Right and Back
/// go into the current section's page.
class TvRail extends StatelessWidget {
  final FocusNode node;

  /// Index [section] is the rail's [section]th destination.
  final ValueChanged<int> onSelect;

  /// Back into the page.
  final VoidCallback onExit;
  final Widget child;

  const TvRail({super.key, required this.node, required this.onSelect, required this.onExit, required this.child});

  /// Focus on destination [section].
  static void enter(FocusNode node, int section) {
    final nodes = _controls(node, Axis.vertical);
    if (section >= 0 && section < nodes.length) nodes[section].requestFocus();
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final nodes = _controls(node, Axis.vertical);
    if (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowDown) {
      _step(nodes, key == LogicalKeyboardKey.arrowDown ? 1 : -1);
    } else if (kTvActivateKeys.contains(key)) {
      if (event is! KeyDownEvent) return KeyEventResult.handled;
      final at = nodes.indexWhere((n) => n.hasPrimaryFocus);
      if (at >= 0) onSelect(at);
    } else if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.escape) {
      onExit();
    } else if (key != LogicalKeyboardKey.arrowLeft) {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
        focusNode: node,
        skipTraversal: true,
        onKeyEvent: (_, event) => _onKey(event),
        child: ListenableBuilder(
          listenable: FocusManager.instance,
          builder: (context, child) {
            final focused = FocusManager.instance.primaryFocus;
            final box = context.findRenderObject();
            Rect? ring;
            if (focused != null && focused != node && node.hasFocus && box is RenderBox && box.hasSize) {
              ring = focused.rect.shift(-box.localToGlobal(Offset.zero));
            }
            return Stack(children: [
              child!,
              if (ring != null)
                Positioned.fromRect(
                  rect: ring,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: Theme.of(context).colorScheme.primary, width: UIConstants.s(kTvFocusRingWidth)),
                        borderRadius: BorderRadius.circular(UIConstants.s(kTvFocusRingRadius)),
                      ),
                    ),
                  ),
                ),
            ]);
          },
          child: child,
        ),
      );
}

/// A row of buttons' keys in TV mode (a page header, a selection bar):
/// Left / Right move along its buttons (Left from the first to the rail),
/// Select presses one, Down and Back leave it ([onExit]), Up goes to
/// [onUp] (the header's goes nowhere). Every arrow stops here, so none
/// reaches the page's own keys around it.
class TvRow extends StatelessWidget {
  final FocusNode node;
  final VoidCallback onExit;
  final VoidCallback? onUp;

  /// Off (not TV): just [child].
  final bool enabled;
  final Widget child;

  const TvRow({super.key, required this.node, required this.onExit, this.onUp, required this.enabled, required this.child});

  /// Focus on the row's first button; false with none.
  static bool enter(FocusNode node) {
    final nodes = _controls(node, Axis.horizontal);
    if (nodes.isEmpty) return false;
    nodes.first.requestFocus();
    return true;
  }

  KeyEventResult _onKey(BuildContext context, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final nodes = _controls(node, Axis.horizontal);
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (!_step(nodes, -1)) TvNav.maybeOf(context)?.toRail();
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _step(nodes, 1);
    } else if (key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.escape) {
      onExit();
    } else if (kTvActivateKeys.contains(key)) {
      if (event is KeyDownEvent) _activateFocused();
    } else if (key == LogicalKeyboardKey.arrowUp) {
      onUp?.call();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => !enabled
      ? child
      : Focus(focusNode: node, skipTraversal: true, onKeyEvent: (_, event) => _onKey(context, event), child: child);
}

/// A page header's keys in TV mode: a [TvRow] (Up goes nowhere).
class TvHeader extends StatelessWidget implements PreferredSizeWidget {
  final FocusNode node;
  final VoidCallback onExit;
  final bool enabled;
  final PreferredSizeWidget child;

  const TvHeader({super.key, required this.node, required this.onExit, required this.enabled, required this.child});

  @override
  Size get preferredSize => child.preferredSize;

  /// Focus on the header's first button; false with none.
  static bool enter(FocusNode node) => TvRow.enter(node);

  @override
  Widget build(BuildContext context) => TvRow(node: node, onExit: onExit, enabled: enabled, child: child);
}
