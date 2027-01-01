// The reader's book panels: the book info popup (I, or a tap on the title)
// and the card offering the next or previous book at either end of a book.
//
// port: ui/base_reader.py (AdjacentBookPopover, _handle_boundary),
//       ui/views/local_reader.py and feed_reader.py
//       (_on_header_title_clicked -> MiniDetailPopover)

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../data/images/image_providers.dart';
import '../../data/local/local_covers.dart';
import '../../data/providers.dart';
import '../../data/reader/reader_book.dart';
import '../components/bubble_painter.dart';
import '../components/mini_detail_popover.dart';
import '../feed/cover_image.dart';
import '../style/ui_constants.dart';

// Sizes before UI scaling (Python AdjacentBookPopover).
const double kAdjacentCardWidth = 280;
const double kAdjacentCoverWidth = 180;
const double kAdjacentCoverHeight = 270;
const double _kAdjacentPadding = 20;
const double _kAdjacentSpacing = 15;
const double _kAdjacentHeaderFont = 14;
const double _kAdjacentTitleFont = 15;
const double _kAdjacentTitleLines = 3;
const double _kCoverRadius = 4;
const double _kArrowWidth = 15; // BubblePainter's arrow

/// Python: the card sits this far in from the side it points to.
const double kAdjacentSideInset = 40;

/// In continuous mode the card sits this far from the screen's top (the
/// previous book) or bottom (the next) (Python _handle_boundary: s(80)).
const double kAdjacentEndInset = 80;

/// The book info popup's width with the cover (Python MiniDetailPopover).
const double kInfoWidthWithCover = 460;
const double _kInfoCoverWidth = 140;



/// A book's cover: a catalog cover through the catalog's cover cache, or a
/// library comic's thumbnail. "No Cover" when there is none.
class BookCoverView extends ConsumerWidget {
  final BookCover? cover;
  final double width;
  final Map<String, Color> colors;
  const BookCoverView({super.key, required this.cover, required this.width, required this.colors});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final none = Center(
      child: Text(context.l10n.readerNoCover, style: TextStyle(color: colors['content_secondary'])),
    );
    return switch (cover) {
      RemoteBookCover(:final url, :final auth) =>
        CoverImage(url: url, cache: ref.read(coverCacheProvider(auth)), displayWidth: width, placeholder: none),
      LocalBookCover(:final filePath) => switch (ref.watch(appDataDirProvider).valueOrNull) {
          final dataDir? when File(localCoverPath(dataDir, filePath)).existsSync() =>
            Image.file(File(localCoverPath(dataDir, filePath)), fit: BoxFit.contain),
          _ => none,
        },
      null => none,
    };
  }
}

/// Python AdjacentBookPopover: "Next Comic" / "Previous Comic", the cover
/// and the title, in a bubble pointing to the side the book lies on.
class AdjacentBookCard extends StatelessWidget {
  final ShelfBook book;

  /// +1 for the next book, -1 for the previous one.
  final int direction;

  /// 'left' or 'right': the side the arrow points to.
  final String arrowSide;
  final Map<String, Color> colors;
  final VoidCallback onTap;

  const AdjacentBookCard({
    super.key,
    required this.book,
    required this.direction,
    required this.arrowSide,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final arrow = s(_kArrowWidth);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: CustomPaint(
          painter: BubblePainter(
            backgroundColor: colors['card_bg']!,
            borderColor: colors['brand_primary']!,
            arrowSide: arrowSide,
          ),
          // The arrow adds to the side it points from.
          child: Container(
            width: s(kAdjacentCardWidth) + (arrowSide == 'left' || arrowSide == 'right' ? arrow : 0),
            padding: EdgeInsets.only(
              left: s(_kAdjacentPadding) + (arrowSide == 'left' ? arrow : 0),
              right: s(_kAdjacentPadding) + (arrowSide == 'right' ? arrow : 0),
              top: s(_kAdjacentPadding) + (arrowSide == 'top' ? arrow : 0),
              bottom: s(_kAdjacentPadding) + (arrowSide == 'bottom' ? arrow : 0),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  direction > 0 ? context.l10n.readerNextComic : context.l10n.readerPreviousComic,
                  style: TextStyle(
                    color: colors['brand_primary'],
                    fontWeight: FontWeight.bold,
                    fontSize: s(_kAdjacentHeaderFont),
                  ),
                ),
                SizedBox(height: s(_kAdjacentSpacing)),
                Container(
                  width: s(kAdjacentCoverWidth),
                  height: s(kAdjacentCoverHeight),
                  decoration: BoxDecoration(
                    color: colors['bg_main'],
                    border: Border.all(color: colors['layout_divider']!),
                    borderRadius: BorderRadius.circular(s(_kCoverRadius)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: BookCoverView(cover: book.cover, width: s(kAdjacentCoverWidth), colors: colors),
                ),
                SizedBox(height: s(_kAdjacentSpacing)),
                Text(
                  book.title,
                  key: const ValueKey('adjacent-title'),
                  textAlign: TextAlign.center,
                  maxLines: _kAdjacentTitleLines.toInt(),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors['content_primary'],
                    fontWeight: FontWeight.bold,
                    fontSize: s(_kAdjacentTitleFont),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The book info popup, its arrow pointing up at the header's title. The
/// cover is left out when the screen is too narrow for it.
class ReaderBookInfo extends StatelessWidget {
  final BookInfo info;
  final double maxWidth;
  final Map<String, Color> colors;

  /// Compact (phone) screens: as the browser's quick details, no cover but
  /// the [title] and [subtitle], which the header may cut short there.
  final bool compact;
  final String? title;
  final String? subtitle;

  /// The text's scale (MiniDetailPopover.textScale).
  final double textScale;

  const ReaderBookInfo(
      {super.key,
      required this.info,
      required this.maxWidth,
      required this.colors,
      this.compact = false,
      this.title,
      this.subtitle,
      this.textScale = 1.0});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final withCover = !compact && maxWidth >= s(kInfoWidthWithCover);
    // Larger than the space: shrink it to fit.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: miniDetailFromData(
        // No series line: the reader's labels (its top bar's, or the
        // compact popover's own) already carry the series.
        {...info.data}..remove('series'),
        colors: colors,
        showCover: withCover,
        cover: withCover ? BookCoverView(cover: info.cover, width: s(_kInfoCoverWidth), colors: colors) : null,
        title: compact ? title : null,
        subtitle: compact ? subtitle : null,
        arrowSide: 'top',
        textScale: textScale,
      ),
    );
  }
}

