import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'section_header.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import 'book_card.dart';
import 'card_grid.dart';
import 'card_ribbon.dart';

class GroupedSection extends ConsumerStatefulWidget {
  final String title;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final bool initialCollapsed;
  final bool initialGridView;
  final String? displayCount;
  final ValueChanged<bool>? onToggleCollapsed;
  final List<Widget>? contextMenuItems;

  /// Its cards' geometry: the same grid and ribbon as the catalog's.
  final CardMetrics metrics;

  const GroupedSection({
    super.key,
    required this.title,
    required this.metrics,
    required this.itemCount,
    required this.itemBuilder,
    this.initialCollapsed = false,
    this.initialGridView = false,
    this.displayCount,
    this.onToggleCollapsed,
    this.contextMenuItems,
  });

  @override
  ConsumerState<GroupedSection> createState() => GroupedSectionState();
}

class GroupedSectionState extends ConsumerState<GroupedSection> {
  late bool _isCollapsed;
  late bool _isGridView;

  @override
  void initState() {
    super.initState();
    _isCollapsed = widget.initialCollapsed;
    _isGridView = widget.initialGridView;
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

  void _toggleViewMode() {
    setState(() {
      _isGridView = !_isGridView;
      if (_isCollapsed) {
        _isCollapsed = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    double s(double val) => UIConstants.s(val);

    // Lined up with the cards below, as the catalog's headers.
    final header = Padding(
      padding: cardGridPadding,
      child: SectionHeaderRow(
        title: widget.title,
        collapsed: _isCollapsed,
        colors: colors,
        onToggle: _toggleCollapsed,
        trailingText: widget.displayCount,
        menuItems: widget.contextMenuItems,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        if (!_isCollapsed) ...[
          SizedBox(height: s(8.0)),
          if (_isGridView)
            CardGrid(count: widget.itemCount, metrics: widget.metrics, builder: (i) => widget.itemBuilder(context, i))
          else
            CardRibbon(
              itemCount: widget.itemCount,
              itemBuilder: widget.itemBuilder,
              cardHeight: widget.metrics.height,
              itemExtent: widget.metrics.width,
              padding: cardGridPadding,
            ),
          SizedBox(height: s(16.0)),
        ],
      ],
    );
  }
}
