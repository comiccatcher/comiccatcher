// The bar under the header while select mode is on: Cancel, how many are
// selected, and the view's actions (on once something is selected). On a
// phone the buttons are icons, their names as tooltips.
//
// port: ui/views/base_browser.py (selection_bar, create_bulk_selection_button),
//       views/feed_browser.py and views/local_library.py (their buttons)

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../keys/tv_focus.dart';
import '../style/ui_constants.dart';
import '../style/window_size.dart';
import 'app_icon.dart';

/// The bar's button icons.
const double kSelectionBarIconSize = 16;

/// Select mode is a state of its own, not more header: the header's colour
/// tinted with this much of the accent, an accent edge below it (before UI
/// scaling), and the count bold in the text colour.
const double kSelectionBarTint = 0.14;
const double kSelectionBarEdge = 2;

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
      decoration: BoxDecoration(
        color: Color.alphaBlend(colors['brand_primary']!.withValues(alpha: kSelectionBarTint), colors['bg_header']!),
        border: Border(bottom: BorderSide(color: colors['brand_primary']!, width: s(kSelectionBarEdge))),
      ),
      padding: EdgeInsets.symmetric(horizontal: UIConstants.layoutMarginDefault),
      child: Row(
        children: [
          button(context.l10n.commonCancel, 'close', onCancel),
          SizedBox(width: UIConstants.layoutMarginDefault),
          Expanded(
            child: Text(context.l10n.itemCount(count),
                style: TextStyle(color: colors['content_primary'], fontWeight: FontWeight.bold)),
          ),
          for (final a in actions) button(a.label, a.iconName, count > 0 ? a.onPressed : null),
        ],
      ),
    );
    if (node == null) return bar;
    return TvRow(node: node, onExit: tvDown!, onUp: tvUp, enabled: true, child: bar);
  }
}
