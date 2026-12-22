// The header of a collapsible section: chevron, title, an optional button
// right after the title, and optional trailing text. Shared by the feed
// browser's sections and the library's groups, in the library's style.
//
// port: ui/components/section_header.py (SectionHeader: toggle button,
//       title, action widget). Python draws the chevron in another colour;
//       v2 follows the Flutter library's style for now.

import 'package:flutter/material.dart';

import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

// Sizes before UI scaling.
const double _kChevronSize = 18;
const double _kChevronGap = 8;
const double _kPadV = 8;
const double _kAfterTitleGap = 8;
const double _kTrailingFont = 12;

class SectionHeaderRow extends StatelessWidget {
  final String title;
  final bool collapsed;
  final Map<String, Color> colors;
  final VoidCallback onToggle;

  /// Right after the title (the browser's "More" button).
  final Widget? afterTitle;

  /// At the far end (the library's item count).
  final String? trailingText;

  const SectionHeaderRow({
    super.key,
    required this.title,
    required this.collapsed,
    required this.colors,
    required this.onToggle,
    this.afterTitle,
    this.trailingText,
  });

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    return Semantics(
      button: true,
      expanded: !collapsed,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: s(_kPadV)),
          child: Row(
            children: [
              Icon(
                getIconData(collapsed ? 'chevron_right' : 'chevron_down'),
                color: colors['content_primary'],
                size: s(_kChevronSize),
              ),
              SizedBox(width: s(_kChevronGap)),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: UIConstants.fontSizeSectionHeader,
                    fontWeight: FontWeight.bold,
                    color: colors['content_primary'],
                  ),
                ),
              ),
              if (afterTitle != null) ...[
                SizedBox(width: s(_kAfterTitleGap)),
                afterTitle!,
              ],
              const Spacer(),
              if (trailingText != null)
                Text(
                  trailingText!,
                  style: TextStyle(fontSize: s(_kTrailingFont), color: colors['content_secondary']),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
