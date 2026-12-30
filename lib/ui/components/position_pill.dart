// A small rounded label telling where you are, shown briefly over the
// content: the catalog's scroll position while scrolling, the reader's
// page number on a turn.

import 'package:material_ui/material_ui.dart';

import '../style/ui_constants.dart';

/// How see-through the pill's background is (barely: it stays readable).
const double kPositionPillOpacity = 0.92;

class PositionPill extends StatelessWidget {
  final String text;
  final Map<String, Color> colors;
  const PositionPill({super.key, required this.text, required this.colors});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors['bg_header']!.withValues(alpha: kPositionPillOpacity),
          borderRadius: BorderRadius.circular(UIConstants.s(14)),
          border: Border.all(color: colors['layout_divider']!),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: UIConstants.s(12), vertical: UIConstants.s(6)),
          child: Text(
            text,
            style: TextStyle(color: colors['content_primary'], fontSize: UIConstants.fontSizeStatus),
          ),
        ),
      ),
    );
  }
}
