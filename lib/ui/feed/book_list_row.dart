// A book as a list row (a catalog's or the library's Layout: Lists): its
// cover, its title and a line under it, in a joined card as the
// navigation rows. The row
// carries what the book's card does: quick details, select mode's check,
// the keyboard cursor's ring.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/feed/feed_page.dart';
import '../../data/images/cover_cache.dart';
import '../../data/reader/catalog_books.dart';
import '../../l10n/l10n.dart';
import '../components/book_card.dart' show ReadingProgressBar, SelectionBadge, kReadCoverOpacity, progressShown;
import '../style/ui_constants.dart';
import 'cover_image.dart';
import 'nav_list_row.dart';

/// Sizes (before UI scaling). A list holding books has rows of this
/// height, its navigation rows too (a list's rows are all one height, for
/// the fast scrubber).
const double kBookRowHeight = 80;
const double kBookRowCoverWidth = 44;
const double kBookRowCoverHeight = 66;
const double kBookRowCoverRadius = 3;
const double kBookRowGap = 14;
const double kBookRowLineGap = 3;

/// A loading row's bars, in place of the title and the line.
const double kBookRowSkeletonTitle = 180;
const double kBookRowSkeletonLine = 110;
const double kBookRowSkeletonTitleHeight = 12;
const double kBookRowSkeletonLineHeight = 10;
const double kBookRowSkeletonGap = 8;

/// Marks a row's title and line ([bookRowTextEnd]).
const Key _kTextKey = ValueKey('book-row-text');

/// Where the title or line of the book row built in [row] (its context, or
/// one around it) ends on screen (global x), whichever ends further right;
/// null if it isn't laid out.
double? bookRowTextEnd(BuildContext row) {
  double? end;
  void lines(Element e) {
    final box = e.renderObject;
    if (e.widget is RichText && box is RenderBox && box.hasSize) {
      final right = box.localToGlobal(Offset(box.size.width, 0)).dx;
      end = math.max(end ?? right, right);
    }
    e.visitChildren(lines);
  }

  void find(Element e) => e.widget.key == _kTextKey ? e.visitChildren(lines) : e.visitChildren(find);
  if (row is Element) row.visitChildren(find);
  return end;
}

/// What a book row's quick details go beside, the row at [row] (global)
/// built in [built]: the point it was right-clicked or long-pressed at
/// ([at]), else (the keyboard, a TV remote) its text, up to where its
/// title or line ends.
Rect bookRowPopoverTarget(BuildContext? built, Rect row, Offset? at) {
  if (at != null) return Rect.fromLTRB(at.dx, row.top, at.dx, row.bottom);
  final end = built == null ? null : bookRowTextEnd(built);
  return end == null ? row : Rect.fromLTRB(row.left, row.top, end, row.bottom);
}

class BookListRow extends StatelessWidget {
  /// The book, or null while its page is loading.
  final FeedItem? item;

  /// Its place in the list: the card's rounded ends.
  final bool first;
  final bool last;
  final CoverCache covers;
  final Map<String, Color> colors;
  final VoidCallback? onTap;

  /// Quick details: a right-click, or a long press on touch, given where
  /// (global) the pointer went down.
  final void Function(Offset at)? onMenu;

  /// The keyboard cursor is on it: an accent ring.
  final bool atCursor;

  /// Selected (select mode): the card's check badge, at the right.
  final bool selected;

  /// The catalog's Label Focus is Series ([catalogBookLines]).
  final bool seriesFirst;

  const BookListRow({
    super.key,
    required this.item,
    required this.first,
    required this.last,
    required this.covers,
    required this.colors,
    this.onTap,
    this.onMenu,
    this.atCursor = false,
    this.selected = false,
    this.seriesFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    final it = item;
    final cover = it?.coverUrl;
    final lines = it == null ? null : catalogBookLines(it, seriesFirst: seriesFirst);
    return BookRow(
      first: first,
      last: last,
      colors: colors,
      title: lines?.title,
      line: lines?.line,
      cover: cover == null || cover.isEmpty
          ? null
          : CoverImage(
              url: cover, cache: covers, displayWidth: UIConstants.s(kBookRowCoverWidth), placeholder: const SizedBox.shrink()),
      onTap: onTap,
      onMenu: onMenu,
      atCursor: atCursor,
      selected: selected,
    );
  }
}

/// A book as a list row, whoever's (a catalog's, the library's): its
/// [cover] in a well, its [title] (null while loading: bars in its place)
/// and a [line] under it; a reading [progress] bar under the cover (a
/// [finished] one dimmed), select mode's check when [selected].
class BookRow extends StatelessWidget {
  final bool first;
  final bool last;
  final Map<String, Color> colors;
  final String? title;
  final String? line;
  final Widget? cover;
  final double progress;
  final bool finished;
  final VoidCallback? onTap;

  /// Quick details: a right-click, or a long press on touch, given where
  /// (global) the pointer went down.
  final void Function(Offset at)? onMenu;
  final bool atCursor;
  final bool selected;

  const BookRow({
    super.key,
    required this.first,
    required this.last,
    required this.colors,
    required this.title,
    this.line,
    this.cover,
    this.progress = 0,
    this.finished = false,
    this.onTap,
    this.onMenu,
    this.atCursor = false,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    double s(double v) => UIConstants.s(v);
    final title = this.title;
    final loading = title == null;
    final well = colors['bg_item_hover'];
    Widget bar(double width, double height) => Container(width: s(width), height: s(height), color: well);
    final cover = this.cover;
    final row = ListRowCard(
      first: first,
      last: last,
      colors: colors,
      atCursor: atCursor,
      onTap: loading ? null : onTap,
      onMenu: loading ? null : onMenu,
      child: Row(children: [
        Container(
          width: s(kBookRowCoverWidth),
          height: s(kBookRowCoverHeight),
          decoration: BoxDecoration(
            color: well,
            borderRadius: BorderRadius.circular(s(kBookRowCoverRadius)),
            border: Border.all(color: colors['card_border']!),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(fit: StackFit.expand, children: [
            if (cover != null) finished ? Opacity(opacity: kReadCoverOpacity, child: cover) : cover,
            if (progressShown(progress, finished))
              Align(
                alignment: Alignment.bottomCenter,
                child: ReadingProgressBar(progress: progress, finished: finished, colors: colors),
              ),
          ]),
        ),
        SizedBox(width: s(kBookRowGap)),
        Expanded(
          child: Column(
            key: _kTextKey,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: loading
                ? [
                    bar(kBookRowSkeletonTitle, kBookRowSkeletonTitleHeight),
                    SizedBox(height: s(kBookRowSkeletonGap)),
                    bar(kBookRowSkeletonLine, kBookRowSkeletonLineHeight),
                  ]
                : [
                    Text(title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: colors['content_primary'], fontSize: s(kNavRowFont), fontWeight: FontWeight.w500)),
                    if (line case final line? when line.isNotEmpty) ...[
                      SizedBox(height: s(kBookRowLineGap)),
                      Text(line,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colors['content_secondary'], fontSize: s(kNavRowSmallFont))),
                    ],
                  ],
          ),
        ),
        if (selected) ...[SizedBox(width: s(kNavRowGap)), SelectionBadge(colors: colors)],
      ]),
    );
    return Semantics(
      button: !loading,
      label: title ?? context.l10n.cardLoading,
      child: row,
    );
  }
}
