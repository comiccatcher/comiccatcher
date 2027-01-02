// The one card painter, for the catalog browser, the library and the detail
// pages' carousels, as Python's BaseCardDelegate.paint_card serves the feed
// and library delegates alike: a book (its cover, or a fallback), a folder
// (its thumbnail with a folder badge, or the folder drawing with a branding
// logo), or a loading skeleton; under the cover an optional progress strip
// and the title. Callers adapt their items to it (feed/feed_card.dart,
// the library's cards), as Python's delegates fill a CardConfig.
//
// port: ui/components/base_card_delegate.py (CardConfig, paint_card,
//       draw_folder_stack, draw_progress_bar, _draw_skeleton),
//       ui/theme_manager.py (card sizes, get_card_height)

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../feed/elided_label.dart';
import '../style/ui_constants.dart';
import 'app_icon.dart';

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

/// The app's icon (Python ThemeManager.get_app_icon), the library
/// folders' branding.
const String kAppIconAsset = 'assets/app_icon.png';

/// Python draw_cover_pixmap(opacity=0.5): a read comic's dimmed cover.
const double kReadCoverOpacity = 0.5;

/// Python draw_progress_bar: the bar's track, QColor(0, 0, 0, 100).
const Color kProgressTrack = Color.fromARGB(100, 0, 0, 0);

/// Python shows the bar only for 0 < progress < 0.99.
const double kProgressShownBelow = 0.99;

/// Card geometry for a card scale (the card size setting).
class CardMetrics {
  final double width;
  final double coverHeight;
  final bool showLabels;

  /// A strip under the cover for a progress bar (Python
  /// reserve_progress_space: the library's cards; the catalog's have none).
  final bool reserveProgress;

  const CardMetrics._(this.width, this.coverHeight, this.showLabels, this.reserveProgress);

  factory CardMetrics.of(double cardScale, {required bool showLabels, bool reserveProgress = false}) =>
      CardMetrics._(UIConstants.cardWidthAt(cardScale), UIConstants.cardCoverHeightAt(cardScale), showLabels, reserveProgress);

  double get _p => UIConstants.cardPadding;

  /// The progress strip: a gap, then the bar's area.
  double get progressStrip => reserveProgress ? UIConstants.progressBarGap + UIConstants.progressBarTotalHeight : 0;

  /// Python `get_card_height(show_labels, reserve_progress_space)`.
  double get height =>
      UIConstants.cardMarginTop +
      _p * 4 +
      coverHeight +
      progressStrip +
      (showLabels ? _p + UIConstants.cardLabelHeight : 0);

  /// Insets of the rounded card box within the card's cell.
  EdgeInsets get boxInsets => EdgeInsets.fromLTRB(_p, _p + UIConstants.cardMarginTop, _p, _p);

  /// A card's slot in a carousel: the card and the gap after it.
  double get ribbonExtent => width + UIConstants.ribbonCardGap;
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

/// A folder's branding logo at a size, in a colour (for a monochrome icon).
typedef FolderBranding = Widget Function(double size, Color color);

/// The app's icon as a folder's branding (Python badge_icon_name="app_logo").
Widget appIconBranding(double size, Color _) => Image.asset(kAppIconAsset, width: size, height: size);

/// A card: [title] null is a loading skeleton.
class BookCard extends StatelessWidget {
  final String? title;
  final CardMetrics metrics;
  final Map<String, Color> colors;

  /// The cover, given what to show while it loads or if it fails; null for
  /// none (a book's fallback icon, a folder's drawing).
  final Widget Function(Widget placeholder)? cover;
  final bool isFolder;

  /// The logo inside a folder that has no thumbnail.
  final FolderBranding branding;

  /// Reading progress, 0 to 1: a bar in the progress strip while under
  /// [kProgressShownBelow] (Python draw_progress_bar).
  final double progress;

  /// Read: the cover dimmed (Python dim_cover), and a full bar in the
  /// success colour (not in Python).
  final bool finished;

  final VoidCallback? onTap;

  /// A right-click or long press: the card's quick details.
  final VoidCallback? onMenu;

  /// The keyboard cursor is on it: an accent ring.
  final bool atCursor;

  /// Selected (select mode): a check badge.
  final bool selected;

  const BookCard({
    super.key,
    required this.title,
    required this.metrics,
    required this.colors,
    required this.branding,
    this.cover,
    this.isFolder = false,
    this.progress = 0,
    this.finished = false,
    this.onTap,
    this.onMenu,
    this.atCursor = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final p = UIConstants.cardPadding;
    final radius = BorderRadius.circular(UIConstants.cardRounding);
    final loading = title == null;

    final skeleton = DecoratedBox(
      decoration: BoxDecoration(color: colors['bg_item_hover'], borderRadius: radius),
    );

    // Python draw_folder_stack: a folder with a thumbnail shows it with a
    // corner badge; one without shows the folder art and no badge.
    final cover = this.cover;
    final folderArt = isFolder ? _FolderArt(colors: colors, branding: branding, labelsOff: !metrics.showLabels) : null;
    final fallback = folderArt ?? _Fallback(isFolder: isFolder, colors: colors);
    Widget art = loading
        ? skeleton
        : cover == null
            ? fallback
            : cover(fallback);
    if (isFolder && cover != null) art = _FolderFrame(colors: colors, child: art);
    // Labels off: folders always carry their title inside the card; books
    // only when they have no cover (Python paint_card / draw_folder_stack).
    if (!loading && !metrics.showLabels) {
      final strip = _InternalLabel(text: title, colors: colors);
      final withStrip = Stack(fit: StackFit.expand, children: [fallback, strip]);
      art = isFolder
          ? Stack(fit: StackFit.expand, children: [art, strip])
          : cover == null
              ? withStrip
              : cover(withStrip);
    }
    if (finished && !isFolder) art = Opacity(opacity: kReadCoverOpacity, child: art);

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
              SizedBox(height: metrics.coverHeight, child: ClipRRect(borderRadius: radius, child: art)),
              if (metrics.reserveProgress)
                SizedBox(
                  height: metrics.progressStrip,
                  child: loading || isFolder ? null : _ProgressBar(progress: progress, finished: finished, colors: colors),
                ),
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
                              text: title,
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

    final sized = SizedBox(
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
    );
    return Semantics(
      button: !loading,
      label: loading ? context.l10n.cardLoading : title,
      // Python helpEvent: the full label on hover, cut off or not. Mouse
      // only: on touch a long press opens quick details.
      child: loading
          ? sized
          : Tooltip(
              message: title,
              triggerMode: TooltipTriggerMode.manual,
              excludeFromSemantics: true,
              child: sized,
            ),
    );
  }
}

/// Python draw_progress_bar: a thin bar, inset from the card's sides and
/// centred in the strip below the gap, the part read in the accent colour
/// on a dark track. A finished comic: the whole bar in the success colour.
class _ProgressBar extends StatelessWidget {
  final double progress;
  final bool finished;
  final Map<String, Color> colors;
  const _ProgressBar({required this.progress, required this.finished, required this.colors});

  @override
  Widget build(BuildContext context) {
    if (!progressShown(progress, finished)) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(
        top: UIConstants.progressBarGap,
        left: UIConstants.progressBarMarginH,
        right: UIConstants.progressBarMarginH,
      ),
      child: Center(child: ReadingProgressBar(progress: progress, finished: finished, colors: colors)),
    );
  }
}

/// Whether a comic's progress shows: finished, or begun and not (nearly)
/// done (Python draw_progress_bar).
bool progressShown(double progress, bool finished) => finished || (progress > 0 && progress < kProgressShownBelow);

/// A comic's reading progress as a thin bar as wide as it's given: the part
/// read in the accent colour on a dark track; finished, the whole bar in
/// the success colour. Shown or not by the caller ([progressShown]).
class ReadingProgressBar extends StatelessWidget {
  final double progress;
  final bool finished;
  final Map<String, Color> colors;
  const ReadingProgressBar({super.key, required this.progress, required this.finished, required this.colors});

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('progress-bar'),
        height: UIConstants.progressBarHeight,
        color: kProgressTrack,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: finished ? 1 : progress,
          heightFactor: 1,
          child: ColoredBox(color: (finished ? colors['status_success'] : colors['brand_primary'])!),
        ),
      );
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
  final bool isFolder;
  final Map<String, Color> colors;
  const _Fallback({required this.isFolder, required this.colors});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: colors['bg_item_hover']!,
      child: Center(
        child: Icon(isFolder ? Icons.folder_outlined : Icons.menu_book_outlined,
            size: UIConstants.s(40), color: colors['content_secondary']!.withValues(alpha: 0.6)),
      ),
    );
  }
}

/// A folder with no thumbnail: a large folder with a branding logo in its
/// middle (the catalog's icon; the app's in the library). When labels are
/// off the folder is smaller and higher, to leave room for the title strip.
/// port: base_card_delegate.py draw_folder_stack (state B)
class _FolderArt extends StatelessWidget {
  final Map<String, Color> colors;
  final FolderBranding branding;
  final bool labelsOff;
  const _FolderArt({required this.colors, required this.branding, required this.labelsOff});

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
            child: branding(brand, color),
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
