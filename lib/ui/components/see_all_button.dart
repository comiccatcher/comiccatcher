// "See All": opens a section's or carousel's full feed. Shared by the feed
// browser's section headers and the detail page's carousels, and placed
// right after the title (Python puts it at the far right of the header).
//
// port: ui/views/scrolled_feed_view.py, paged_feed_view.py and
//       feed_detail.py (the "See All" / "See All (N)" action buttons)

import 'package:flutter/material.dart';

import '../style/ui_constants.dart';
import 'book_card.dart' show cardOutline;

// Sizes (before UI scaling).
const double _kFont = 12;
const double _kIcon = 14;
const double _kPadH = 8;
const double _kPadV = 2;

/// Gap between a title and its See All button.
const double kSeeAllGap = 8;

/// The button's word. Python says "See All"; shortened here to sit
/// beside the title.
const String kSeeAllText = 'More';

/// Python's label rule: the word, with the total when one is known and
/// (where [shown] is given) larger than what is shown.
String seeAllLabel(int? total, {int? shown}) {
  if (total == null || total <= 0) return kSeeAllText;
  if (shown != null && total <= shown) return kSeeAllText;
  return '$kSeeAllText ($total)';
}

class SeeAllButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final Map<String, Color> colors;

  /// TV mode: the D-pad is on it (the card cursor's ring).
  final bool atCursor;

  const SeeAllButton(
      {super.key, required this.label, required this.onPressed, required this.colors, this.atCursor = false});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final brand = colors['brand_primary']!;
    return Material(
      color: colors['brand_subtle'],
      shape: StadiumBorder(side: atCursor ? cardOutline(colors, atCursor: true) : BorderSide.none),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: EdgeInsets.fromLTRB(s(_kPadH), s(_kPadV), s(_kPadH / 2), s(_kPadV)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: TextStyle(color: brand, fontSize: s(_kFont), fontWeight: FontWeight.w600)),
              Icon(Icons.chevron_right, size: s(_kIcon), color: brand),
            ],
          ),
        ),
      ),
    );
  }
}
