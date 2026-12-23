import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'section_header.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../../data/providers.dart';
import 'comic_card.dart';
import 'card_ribbon.dart';

class GroupedSection extends ConsumerStatefulWidget {
  final String title;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final bool initialCollapsed;
  final bool initialGridView;
  final String? displayCount;
  final void Function(Offset)? onContextMenu;
  final ValueChanged<bool>? onToggleCollapsed;
  final List<Widget>? contextMenuItems;

  const GroupedSection({
    super.key,
    required this.title,
    required this.itemCount,
    required this.itemBuilder,
    this.initialCollapsed = false,
    this.initialGridView = false,
    this.displayCount,
    this.onContextMenu,
    this.onToggleCollapsed,
    this.contextMenuItems,
  });

  @override
  ConsumerState<GroupedSection> createState() => GroupedSectionState();
}

class GroupedSectionState extends ConsumerState<GroupedSection> {
  late bool _isCollapsed;
  late bool _isGridView;
  final MenuController _menuController = MenuController();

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
    final settings = ref.watch(settingsProvider);
    double s(double val) => UIConstants.s(val);

    Widget header = GestureDetector(
      onSecondaryTapDown: (details) {
        if (widget.contextMenuItems != null && widget.contextMenuItems!.isNotEmpty) {
          _menuController.open(position: details.localPosition);
        } else if (widget.onContextMenu != null) {
          widget.onContextMenu!(details.globalPosition);
        }
      },
      child: SectionHeaderRow(
        title: widget.title,
        collapsed: _isCollapsed,
        colors: colors,
        onToggle: _toggleCollapsed,
        trailingText: widget.displayCount,
      ),
    );

    if (widget.contextMenuItems != null && widget.contextMenuItems!.isNotEmpty) {
      header = MenuAnchor(
        controller: _menuController,
        menuChildren: widget.contextMenuItems!,
        child: header,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        if (!_isCollapsed) ...[
          SizedBox(height: s(8.0)),
          LayoutBuilder(
            builder: (context, constraints) {
              if (_isGridView) {
                // Vertical Grid Mode
                final columns = libraryColumns(constraints.maxWidth, settings.cardSize);
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: (widget.itemCount / columns).ceil(),
                  itemBuilder: (context, row) => CardGridRow(
                    row: row,
                    columns: columns,
                    count: widget.itemCount,
                    cardWidth: ComicCard.getCardWidth(settings.cardSize),
                    builder: widget.itemBuilder,
                  ),
                );
              } else {
                // Horizontal Ribbon Mode
                return CardRibbon(
                  itemCount: widget.itemCount,
                  itemBuilder: widget.itemBuilder,
                );
              }
            },
          ),
          SizedBox(height: s(16.0)),
        ],
      ],
    );
  }
}

/// The most columns a library grid has.
const int kLibraryMaxColumns = 10;

/// The columns of library cards of [cardSize] that fit [width].
int libraryColumns(double width, String cardSize) =>
    (width / (ComicCard.getCardWidth(cardSize) + UIConstants.cardSpacing)).floor().clamp(1, kLibraryMaxColumns);

/// Row [row] of a library grid: [columns] cards of [count], spaced (the
/// last row's gaps kept).
class CardGridRow extends StatelessWidget {
  final int row;
  final int columns;
  final int count;
  final double cardWidth;
  final IndexedWidgetBuilder builder;

  const CardGridRow({super.key, required this.row, required this.columns, required this.count, required this.cardWidth, required this.builder});

  @override
  Widget build(BuildContext context) {
    final spacing = UIConstants.cardSpacing;
    final start = row * columns;
    return Padding(
      padding: EdgeInsets.only(bottom: spacing),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < columns; i++) ...[
            if (i > 0) SizedBox(width: spacing),
            SizedBox(width: cardWidth, child: start + i < count ? builder(context, start + i) : null),
          ],
        ],
      ),
    );
  }
}
