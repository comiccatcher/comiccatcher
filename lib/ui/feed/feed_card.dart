// Feed cards: book, folder and loading skeleton, sized as in the PyQt app.
//
// port: ui/components/base_card_delegate.py (paint_card, draw_folder_stack,
//       _draw_skeleton), ui/theme_manager.py (card sizes, get_card_height)

import 'package:flutter/material.dart';

import '../../core/feed/feed_page.dart';
import '../../data/images/cover_cache.dart';
import '../../data/providers.dart';
import '../components/app_icon.dart';
import '../style/ui_constants.dart';
import 'cover_image.dart';
import 'elided_label.dart';
import 'feed_icon.dart';

/// Lines of title text under a card, and in the internal label strip.
const int kCardLabelLines = 2;

/// Middle-elide budgets as multiples of the label width (Python: the
/// literal 1.65 in draw_label; ELIDED_TEXT_WIDTH_FACTOR in
/// draw_internal_label). Wider than one line, so two wrapped lines fill.
const double kCardLabelElideFactor = 1.65;
const double kInternalLabelElideFactor = 1.7;

/// Internal label strip background alpha (Python: bg_main, alpha 180).
const int kInternalLabelAlpha = 180;

// Python draw_folder_stack, state B (a folder with no thumbnail).
const double kFolderArtOpacity = 0.8;
const double kFolderBrandingFraction = 1 / 3;
const double kFolderBrandingDrop = 0.05;
const double kFolderLabelsOffMargin = 15;
const double kFolderLabelsOffLift = 12;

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

/// Python draw_keyboard_focus_ring: the cursor's ring is this much wider
/// than a selected card's border, in the accent colour.
const double kCursorRingExtra = 2;

/// Python draw_selection_badge: a selected card's accent check badge, its
/// size, its inset from the box's top right corner, and its outline.
const double kSelectionBadgeSize = 20;
const double kSelectionBadgeInset = 6;
const double kSelectionBadgeOutline = 2;

/// The check's share of the badge.
const double kSelectionCheckShare = 0.7;

/// A card's outline: an accent ring while the keyboard cursor is on it.
BorderSide cardOutline(Map<String, Color> colors, {required bool atCursor}) => atCursor
    ? BorderSide(color: colors['brand_primary']!, width: UIConstants.cardBorderWidthSelected + UIConstants.s(kCursorRingExtra))
    : BorderSide(color: colors['card_border']!, width: UIConstants.cardBorderWidth);

/// A card for [item], or a skeleton while [item] is null.
class FeedCard extends StatelessWidget {
  final FeedItem? item;
  final CardMetrics metrics;
  final CoverCache covers;
  final Map<String, Color> colors;
  final VoidCallback? onTap;

  /// A right-click or long press: the card's quick details.
  final VoidCallback? onMenu;

  /// The catalog's icon, drawn inside folders that have no thumbnail
  /// (Python's branding logo); the generic catalog icon when null.
  final String? brandingUrl;

  /// The keyboard cursor is on it: an accent ring.
  final bool atCursor;

  /// Selected (select mode): a check badge.
  final bool selected;

  const FeedCard({
    super.key,
    required this.item,
    required this.metrics,
    required this.covers,
    required this.colors,
    this.onTap,
    this.onMenu,
    this.brandingUrl,
    this.atCursor = false,
    this.selected = false,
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

    // Python draw_folder_stack: a folder with a thumbnail shows it with a
    // corner badge; one without shows the folder art and no badge.
    final hasCover = it?.coverUrl?.isNotEmpty ?? false;
    final folderArt = isFolder
        ? _FolderArt(colors: colors, covers: covers, brandingUrl: brandingUrl, labelsOff: !metrics.showLabels)
        : null;
    Widget cover = loading
        ? skeleton
        : isFolder && !hasCover
            ? folderArt!
            : CoverImage(
                url: it.coverUrl,
                cache: covers,
                displayWidth: metrics.width - p * 2,
                placeholder: folderArt ?? _Fallback(item: it, colors: colors),
              );
    if (isFolder && hasCover) cover = _FolderFrame(colors: colors, child: cover);
    // Labels off: folders always carry their title inside the card; books
    // only when they have no cover (Python paint_card / draw_folder_stack).
    if (!loading && !metrics.showLabels) {
      final strip = _InternalLabel(text: it.title, colors: colors);
      cover = isFolder
          ? Stack(fit: StackFit.expand, children: [cover, strip])
          : CoverImage(
              url: it.coverUrl,
              cache: covers,
              displayWidth: metrics.width - p * 2,
              placeholder: Stack(fit: StackFit.expand, children: [_Fallback(item: it, colors: colors), strip]),
            );
    }

    final card = Padding(
      padding: metrics.boxInsets,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors['card_bg'],
          borderRadius: radius,
          border: Border.fromBorderSide(cardOutline(colors, atCursor: atCursor)),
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
                        : Align(
                            alignment: Alignment.topCenter,
                            child: ElidedLabel(
                              text: it.title,
                              widthFactor: kCardLabelElideFactor,
                              maxLines: kCardLabelLines,
                              style: TextStyle(color: colors['content_primary'], fontSize: UIConstants.fontSizeCardLabel),
                            ),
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
          child: InkWell(
            onTap: loading ? null : onTap,
            onSecondaryTap: loading ? null : onMenu,
            onLongPress: loading ? null : onMenu,
            borderRadius: radius,
            child: selected
                ? Stack(children: [
                    card,
                    Positioned(
                      top: metrics.boxInsets.top + UIConstants.s(kSelectionBadgeInset),
                      right: metrics.boxInsets.right + UIConstants.s(kSelectionBadgeInset),
                      child: SelectionBadge(colors: colors),
                    ),
                  ])
                : card,
          ),
        ),
      ),
    );
  }
}

/// Python draw_selection_badge: an accent circle, outlined, with a check.
class SelectionBadge extends StatelessWidget {
  final Map<String, Color> colors;
  const SelectionBadge({super.key, required this.colors});

  @override
  Widget build(BuildContext context) {
    final size = UIConstants.s(kSelectionBadgeSize);
    final onAccent = colors['text_on_accent']!;
    return Container(
      key: const ValueKey('selection-badge'),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors['brand_primary'],
        border: Border.all(color: onAccent, width: UIConstants.s(kSelectionBadgeOutline)),
      ),
      child: Icon(Icons.check, size: size * kSelectionCheckShare, color: onAccent),
    );
  }
}

/// Shown when a card has no cover (or it failed): a faint icon.
class _Fallback extends StatelessWidget {
  final FeedItem item;
  final Map<String, Color> colors;
  const _Fallback({required this.item, required this.colors});

  @override
  Widget build(BuildContext context) {
    final isFolder = item.type == ItemType.folder;
    return ColoredBox(
      color: colors['bg_item_hover']!,
      child: Center(
        child: Icon(isFolder ? Icons.folder_outlined : Icons.menu_book_outlined,
            size: UIConstants.s(40), color: colors['content_secondary']!.withValues(alpha: 0.6)),
      ),
    );
  }
}

/// A folder with no thumbnail: a large folder with the catalog's icon in
/// its middle. When labels are off the folder is smaller and higher, to
/// leave room for the title strip.
/// port: base_card_delegate.py draw_folder_stack (state B)
class _FolderArt extends StatelessWidget {
  final Map<String, Color> colors;
  final CoverCache covers;
  final String? brandingUrl;
  final bool labelsOff;
  const _FolderArt({required this.colors, required this.covers, required this.brandingUrl, required this.labelsOff});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final color = colors['content_secondary']!;
    return LayoutBuilder(builder: (context, box) {
      final margin = UIConstants.folderIconMargin + (labelsOff ? s(kFolderLabelsOffMargin) : 0);
      final folder = (box.maxWidth < box.maxHeight ? box.maxWidth : box.maxHeight) - margin;
      if (folder <= 0) return const SizedBox.shrink();
      final x = (box.maxWidth - folder) / 2;
      final y = (box.maxHeight - folder) / 2 - (labelsOff ? s(kFolderLabelsOffLift) : 0);
      final brand = (folder * kFolderBrandingFraction).floorToDouble();
      return Stack(
        children: [
          Positioned(
            left: x,
            top: y,
            child: Opacity(
              opacity: kFolderArtOpacity,
              child: AppIcon('folder', size: folder, color: color),
            ),
          ),
          Positioned(
            left: x + (folder - brand) / 2,
            top: y + (folder - brand) / 2 + folder * kFolderBrandingDrop,
            child: FeedIconImage(url: brandingUrl, cache: covers, size: brand, fallbackColor: color),
          ),
        ],
      );
    });
  }
}

/// Title strip inside the cover area, used when labels are off: two lines,
/// centred, middle-elided, on a translucent background.
/// port: base_card_delegate.py draw_internal_label
class _InternalLabel extends StatelessWidget {
  final String text;
  final Map<String, Color> colors;
  const _InternalLabel({required this.text, required this.colors});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(color: colors['content_primary'], fontSize: UIConstants.fontSizeCardLabel);
    final margin = UIConstants.s(4);
    final probe = TextPainter(
      text: TextSpan(text: 'Ag', style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final line = probe.height;
    probe.dispose();
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.all(margin),
        child: Container(
          height: line * kCardLabelLines + margin,
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors['bg_main']!.withAlpha(kInternalLabelAlpha),
            borderRadius: BorderRadius.circular(margin),
          ),
          alignment: Alignment.center,
          child: ElidedLabel(
            text: text,
            widthFactor: kInternalLabelElideFactor,
            maxLines: kCardLabelLines,
            style: style,
          ),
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
