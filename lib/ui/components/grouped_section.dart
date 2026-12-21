import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'see_all_button.dart';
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
  final VoidCallback? onSeeAll;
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
    this.onSeeAll,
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
      child: InkWell(
        onTap: _toggleCollapsed,
        child: Container(
            padding: EdgeInsets.symmetric(vertical: s(8.0)),
            child: Row(
              children: [
                Icon(
                  _isCollapsed
                      ? getIconData('chevron_right')
                      : getIconData('chevron_down'),
                  color: colors['content_primary'],
                  size: s(18.0),
                ),
                SizedBox(width: s(8.0)),
                Expanded(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: UIConstants.fontSizeSectionHeader,
                      fontWeight: FontWeight.bold,
                      color: colors['content_primary'],
                    ),
                  ),
                ),
                if (widget.displayCount != null)
                  Text(
                    widget.displayCount!,
                    style: TextStyle(
                      fontSize: s(12.0),
                      color: colors['content_secondary'],
                    ),
                  ),
                if (widget.onSeeAll != null) ...[
                  SizedBox(width: s(12.0)),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: s(8.0)),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: widget.onSeeAll,
                    child: Text(
                      kSeeAllText,
                      style: TextStyle(
                        fontSize: s(12.0),
                        fontWeight: FontWeight.bold,
                        color: colors['brand_primary'],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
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
                final cardWidth = ComicCard.getCardWidth(settings.cardSize);
                final gridSpacing = UIConstants.cardSpacing;
                final crossAxisCount =
                    (constraints.maxWidth / (cardWidth + gridSpacing)).floor().clamp(1, 10);

                final rowCount = (widget.itemCount / crossAxisCount).ceil();
                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: rowCount,
                  itemBuilder: (context, rowIndex) {
                    final startIndex = rowIndex * crossAxisCount;
                    final rowItems = <Widget>[];
                    for (var i = 0; i < crossAxisCount; i++) {
                      final itemIndex = startIndex + i;
                      if (itemIndex < widget.itemCount) {
                        rowItems.add(SizedBox(
                          width: cardWidth,
                          child: widget.itemBuilder(context, itemIndex),
                        ));
                      } else {
                        rowItems.add(SizedBox(width: cardWidth));
                      }
                      if (i < crossAxisCount - 1) {
                        rowItems.add(SizedBox(width: gridSpacing));
                      }
                    }
                    return Padding(
                      padding: EdgeInsets.only(bottom: gridSpacing),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: rowItems,
                      ),
                    );
                  },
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
