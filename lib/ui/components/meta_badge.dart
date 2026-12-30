// The detail page's pills: credits, publisher, subjects, genres and web
// links. A clickable one is in the sidebar's colour with a divider-coloured
// edge and the primary text colour; under the mouse it takes the hover
// colour and an accent edge. One that leads nowhere is a faint grey pill
// with secondary text. In TV mode ([MetaBadge.focusable]) a clickable one
// takes the D-pad's focus, ringed, and Select opens it.
//
// port: ui/components/badge.py (Badge)

import 'package:material_ui/material_ui.dart';

import '../style/theme_manager.dart' show kTvFocusRingWidth;
import '../style/ui_constants.dart';

/// Python: border-radius s(10), padding s(1) s(10), a 1 px edge.
const double kBadgeRadius = 10;
const double kBadgePaddingV = 1;
const double kBadgePaddingH = 10;
const double kBadgeEdge = 1;

/// Python's neutral greys for a pill that leads nowhere, the same on every
/// theme: rgba(128, 128, 128, 20) and rgba(128, 128, 128, 50).
const Color kStaticBadgeFill = Color.fromARGB(20, 128, 128, 128);
const Color kStaticBadgeEdge = Color.fromARGB(50, 128, 128, 128);

class MetaBadge extends StatefulWidget {
  final String label;
  final VoidCallback? onTap;
  final Map<String, Color> colors;

  /// TV mode: a clickable pill takes the focus (ringed); Select opens it.
  final bool focusable;

  const MetaBadge(this.label, {super.key, this.onTap, required this.colors, this.focusable = false});

  @override
  State<MetaBadge> createState() => _MetaBadgeState();
}

class _MetaBadgeState extends State<MetaBadge> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final s = UIConstants.s;
    final onTap = widget.onTap;
    final clickable = onTap != null;
    final hot = clickable && (_hovered || _focused);
    final pill = Container(
      padding: EdgeInsets.symmetric(horizontal: s(kBadgePaddingH), vertical: s(kBadgePaddingV)),
      decoration: BoxDecoration(
        color: !clickable ? kStaticBadgeFill : (hot ? colors['bg_item_hover'] : colors['bg_sidebar']),
        borderRadius: BorderRadius.circular(s(kBadgeRadius)),
        border: Border.all(
          color: !clickable ? kStaticBadgeEdge : (hot ? colors['brand_primary']! : colors['layout_divider']!),
          width: s(_focused ? kTvFocusRingWidth : kBadgeEdge),
        ),
      ),
      child: Text(
        widget.label,
        style: TextStyle(
          fontSize: UIConstants.fontSizeBadge,
          color: clickable ? colors['content_primary'] : colors['content_secondary'],
        ),
      ),
    );
    if (!clickable) return pill;
    final mouse = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: pill),
    );
    if (!widget.focusable) return mouse;
    return FocusableActionDetector(
      actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => onTap())},
      onFocusChange: (on) => setState(() => _focused = on),
      child: mouse,
    );
  }
}
