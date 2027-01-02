import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'section_header.dart';
import '../../core/feed/card_cursor.dart' show kHeaderIndex;
import '../feed/card_cursor_controller.dart';
import '../feed/nav_list_row.dart' show navListPadding;
import '../style/theme_manager.dart';
import 'book_card.dart';
import 'card_grid.dart';
import 'card_ribbon.dart';

class GroupedSection extends ConsumerStatefulWidget {
  final String title;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final bool initialCollapsed;
  /// Its cards in a grid, else a ribbon (port: local_library.py
  /// LibrarySection is_grid: the Miscellaneous group).
  final bool gridView;
  final String? displayCount;
  final ValueChanged<bool>? onToggleCollapsed;
  final List<Widget>? contextMenuItems;

  /// Its cards' geometry: the same grid and ribbon as the catalog's.
  final CardMetrics metrics;

  /// Lists: its items as rows this tall (the catalog's lists), not cards.
  final double? rowExtent;

  /// The card cursor, and this section's number to it: the header shows
  /// with the section's top row.
  final CardCursorController? cursor;
  final int? section;

  const GroupedSection({
    super.key,
    required this.title,
    required this.metrics,
    required this.itemCount,
    required this.itemBuilder,
    this.rowExtent,
    this.initialCollapsed = false,
    this.gridView = false,
    this.displayCount,
    this.onToggleCollapsed,
    this.contextMenuItems,
    this.cursor,
    this.section,
  });

  @override
  ConsumerState<GroupedSection> createState() => GroupedSectionState();
}

class GroupedSectionState extends ConsumerState<GroupedSection> {
  late bool _isCollapsed;

  @override
  void initState() {
    super.initState();
    _isCollapsed = widget.initialCollapsed;
  }

  @override
  void didUpdateWidget(GroupedSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCollapsed != oldWidget.initialCollapsed) {
      _isCollapsed = widget.initialCollapsed;
    }
  }

  void _toggleCollapsed() {
    setState(() {
      _isCollapsed = !_isCollapsed;
    });
    if (widget.onToggleCollapsed != null) {
      widget.onToggleCollapsed!(_isCollapsed);
    }
  }

  void setCollapsed(bool collapsed) {
    if (_isCollapsed != collapsed) {
      setState(() {
        _isCollapsed = collapsed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;

    // Lined up with the cards below, as the catalog's headers.
    Widget row(bool atCursor) => Padding(
          padding: cardGridPadding,
          child: SectionHeaderRow(
            title: widget.title,
            collapsed: _isCollapsed,
            colors: colors,
            onToggle: _toggleCollapsed,
            trailingText: widget.displayCount,
            menuItems: widget.contextMenuItems,
            cursor: widget.cursor,
            section: widget.section,
            atCursor: atCursor,
          ),
        );
    final cursor = widget.cursor, section = widget.section;
    // A stop for the keyboard cursor (a TV's D-pad).
    final header = cursor == null || section == null
        ? row(false)
        : CardCursorTarget(
            cursor: cursor, spot: (section: section, index: kHeaderIndex), builder: (context, atCursor) => row(atCursor));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        // The catalog page's spacing: the cards right under the header,
        // nothing after them (Python CollapsibleSection, shared by both).
        if (!_isCollapsed) ...[
          if (widget.rowExtent case final extent?)
            Padding(
              padding: navListPadding,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (var i = 0; i < widget.itemCount; i++) SizedBox(height: extent, child: widget.itemBuilder(context, i)),
              ]),
            )
          else if (widget.gridView)
            CardGrid(count: widget.itemCount, metrics: widget.metrics, builder: (i) => widget.itemBuilder(context, i))
          else
            CardRibbon(
              itemCount: widget.itemCount,
              itemBuilder: widget.itemBuilder,
              cardHeight: widget.metrics.height,
              itemExtent: widget.metrics.ribbonExtent,
              padding: cardGridPadding,
            ),
        ],
      ],
    );
  }
}
