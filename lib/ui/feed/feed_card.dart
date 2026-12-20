// Feed cards: book, folder and loading skeleton, sized as in the PyQt app.
//
// port: ui/components/base_card_delegate.py (paint_card, draw_folder_stack,
//       _draw_skeleton), ui/theme_manager.py (card sizes, get_card_height)

import 'package:flutter/material.dart';

import '../../core/feed/feed_page.dart';
import '../../data/images/cover_cache.dart';
import '../style/ui_constants.dart';
import 'cover_image.dart';

const String kCardSizeSmall = 'small';
const String kCardSizeLarge = 'large';

/// Lines of title text under a card.
const int kCardLabelLines = 2;

/// Card geometry for a size setting ("small", "medium", "large").
class CardMetrics {
  final double width;
  final double coverHeight;
  final bool showLabels;

  const CardMetrics._(this.width, this.coverHeight, this.showLabels);

  factory CardMetrics.of(String size, {required bool showLabels}) => switch (size) {
        kCardSizeSmall => CardMetrics._(UIConstants.cardWidthSmall, UIConstants.cardCoverHeightSmall, showLabels),
        kCardSizeLarge => CardMetrics._(UIConstants.cardWidthLarge, UIConstants.cardCoverHeightLarge, showLabels),
        _ => CardMetrics._(UIConstants.cardWidthMedium, UIConstants.cardCoverHeightMedium, showLabels),
      };

  double get _p => UIConstants.cardPadding;

  /// Python `get_card_height(show_labels, reserve_progress_space=False)`.
  double get height =>
      UIConstants.cardMarginTop + _p * 4 + coverHeight + (showLabels ? _p + UIConstants.cardLabelHeight : 0);

  /// Insets of the rounded card box within the card's cell.
  EdgeInsets get boxInsets => EdgeInsets.fromLTRB(_p, _p + UIConstants.cardMarginTop, _p, _p);
}

/// A card for [item], or a skeleton while [item] is null.
class FeedCard extends StatelessWidget {
  final FeedItem? item;
  final CardMetrics metrics;
  final CoverCache covers;
  final Map<String, Color> colors;
  final VoidCallback? onTap;

  const FeedCard({
    super.key,
    required this.item,
    required this.metrics,
    required this.covers,
    required this.colors,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final it = item;
    final p = UIConstants.cardPadding;
    final radius = BorderRadius.circular(UIConstants.cardRounding);
    final isFolder = it?.type == ItemType.folder;
    final loading = it == null || it.type == ItemType.empty;

    final skeleton = DecoratedBox(
      decoration: BoxDecoration(color: colors['bg_item_hover'], borderRadius: radius),
    );

    Widget cover = loading
        ? skeleton
        : CoverImage(
            url: it.coverUrl,
            cache: covers,
            displayWidth: metrics.width - p * 2,
            placeholder: _Fallback(item: it, colors: colors, showTitle: !metrics.showLabels),
          );
    if (isFolder) cover = _FolderFrame(colors: colors, child: cover);

    final card = Padding(
      padding: metrics.boxInsets,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors['card_bg'],
          borderRadius: radius,
          border: Border.all(color: colors['card_border']!, width: UIConstants.cardBorderWidth),
        ),
        child: Padding(
          padding: EdgeInsets.only(top: p),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: metrics.coverHeight, child: ClipRRect(borderRadius: radius, child: cover)),
              if (metrics.showLabels)
                Padding(
                  padding: EdgeInsets.fromLTRB(p, p, p, 0),
                  child: SizedBox(
                    height: UIConstants.cardLabelHeight - p,
                    child: loading
                        ? const SizedBox.shrink()
                        : Text(
                            it.title,
                            maxLines: kCardLabelLines,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: colors['content_primary'], fontSize: UIConstants.fontSizeCardLabel),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    return Semantics(
      button: !loading,
      label: loading ? 'Loading' : it.title,
      child: SizedBox(
        width: metrics.width,
        height: metrics.height,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(onTap: loading ? null : onTap, borderRadius: radius, child: card),
        ),
      ),
    );
  }
}

/// Shown when a card has no cover (or it failed): an icon, plus the title
/// when labels are hidden (as Python's internal backup label).
class _Fallback extends StatelessWidget {
  final FeedItem item;
  final Map<String, Color> colors;
  final bool showTitle;
  const _Fallback({required this.item, required this.colors, required this.showTitle});

  @override
  Widget build(BuildContext context) {
    final isFolder = item.type == ItemType.folder;
    return ColoredBox(
      color: colors['bg_item_hover']!,
      child: Padding(
        padding: EdgeInsets.all(UIConstants.cardPadding * 2),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isFolder ? Icons.folder_outlined : Icons.menu_book_outlined,
                size: UIConstants.s(40), color: colors['content_secondary']!.withValues(alpha: 0.6)),
            if (showTitle) ...[
              SizedBox(height: UIConstants.cardPadding),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: colors['content_secondary'], fontSize: UIConstants.fontSizeCardLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Folder treatment: a divider-coloured frame and a folder badge.
class _FolderFrame extends StatelessWidget {
  final Widget child;
  final Map<String, Color> colors;
  const _FolderFrame({required this.child, required this.colors});

  @override
  Widget build(BuildContext context) {
    final badge = UIConstants.folderBadgeSize;
    final margin = UIConstants.cardPadding;
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned(
          left: margin,
          top: margin,
          width: badge,
          height: badge,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors['card_bg']!.withValues(alpha: 0.85),
              border: Border.all(color: colors['layout_divider']!, width: UIConstants.s(2)),
            ),
            child: Icon(Icons.folder, size: badge * 0.55, color: colors['brand_primary']),
          ),
        ),
      ],
    );
  }
}
