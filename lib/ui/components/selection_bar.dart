// The bar under the header while select mode is on: Cancel, how many are
// selected, and the view's actions (on once something is selected). On a
// phone the buttons are icons, their names as tooltips.
//
// port: ui/views/base_browser.py (selection_bar, create_bulk_selection_button),
//       views/feed_browser.py and views/local_library.py (their buttons)

import 'package:flutter/material.dart';

import '../keys/tv_focus.dart';
import '../style/ui_constants.dart';
import '../style/window_size.dart';
import 'app_icon.dart';

/// Python btn_select's tooltip.
const String kSelectModeLabel = 'Select Mode';

/// The bar's button icons.
const double kSelectionBarIconSize = 16;

/// Python's "N item(s)".
String itemCount(int n) => '$n item${n == 1 ? '' : 's'}';

class SelectionBarAction {
  final String label;
  final String iconName;
  final VoidCallback onPressed;

  const SelectionBarAction({required this.label, required this.iconName, required this.onPressed});
}

class SelectionBar extends StatelessWidget {
  final int count;
  final Map<String, Color> colors;
  final VoidCallback onCancel;
  final List<SelectionBarAction> actions;

  /// TV mode: the bar is a [TvRow] on [tvNode]; Down goes to the cards
  /// ([tvDown]), Up to the header ([tvUp]).
  final FocusNode? tvNode;
  final VoidCallback? tvDown;
  final VoidCallback? tvUp;

  const SelectionBar({
    super.key,
    required this.count,
    required this.colors,
    required this.onCancel,
    required this.actions,
    this.tvNode,
    this.tvDown,
    this.tvUp,
  }) : assert(tvNode == null || tvDown != null);

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final compact = WindowSizeClass.of(context).isCompact;
    Widget button(String label, String icon, VoidCallback? onPressed) {
      final color = colors[onPressed == null ? 'content_secondary' : 'brand_primary'];
      final glyph = AppIcon(icon, size: s(kSelectionBarIconSize), color: color);
      return compact
          ? IconButton(tooltip: label, onPressed: onPressed, icon: glyph)
          : TextButton.icon(onPressed: onPressed, icon: glyph, label: Text(label, style: TextStyle(color: color)));
    }

    final node = tvNode;
    final bar = Container(
      key: const ValueKey('selection-bar'),
      color: colors['bg_header'],
      padding: EdgeInsets.symmetric(horizontal: UIConstants.layoutMarginDefault),
      child: Row(
        children: [
          button('Cancel', 'close', onCancel),
          SizedBox(width: UIConstants.layoutMarginDefault),
          Expanded(child: Text(itemCount(count), style: TextStyle(color: colors['content_secondary']))),
          for (final a in actions) button(a.label, a.iconName, count > 0 ? a.onPressed : null),
        ],
      ),
    );
    if (node == null) return bar;
    return TvRow(node: node, onExit: tvDown!, onUp: tvUp, enabled: true, child: bar);
  }
}
