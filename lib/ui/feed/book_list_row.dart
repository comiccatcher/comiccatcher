// A catalog's book as a list row (Layout: Lists): its cover, its title
// and a line under it, in a joined card as the navigation rows. The row
// carries what the book's card does: quick details, select mode's check,
// the keyboard cursor's ring.

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/feed/feed_page.dart';
import '../../data/images/cover_cache.dart';
import '../../data/reader/catalog_books.dart';
import '../../l10n/l10n.dart';
import '../components/book_card.dart' show SelectionBadge;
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
    double s(double v) => UIConstants.s(v);
    final it = item;
    final well = colors['bg_item_hover'];
    final cover = it?.coverUrl;
    final lines = it == null ? null : catalogBookLines(it, seriesFirst: seriesFirst);
    Widget bar(double width, double height) => Container(width: s(width), height: s(height), color: well);
    final row = ListRowCard(
      first: first,
      last: last,
      colors: colors,
      atCursor: atCursor,
      onTap: it == null ? null : onTap,
      onMenu: it == null ? null : onMenu,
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
          child: cover == null || cover.isEmpty
              ? null
              : CoverImage(url: cover, cache: covers, displayWidth: s(kBookRowCoverWidth), placeholder: const SizedBox.shrink()),
        ),
        SizedBox(width: s(kBookRowGap)),
        Expanded(
          child: Column(
            key: _kTextKey,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: lines == null
                ? [
                    bar(kBookRowSkeletonTitle, kBookRowSkeletonTitleHeight),
                    SizedBox(height: s(kBookRowSkeletonGap)),
                    bar(kBookRowSkeletonLine, kBookRowSkeletonLineHeight),
                  ]
                : [
                    Text(lines.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: colors['content_primary'], fontSize: s(kNavRowFont), fontWeight: FontWeight.w500)),
                    if (lines.line case final line?) ...[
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
      button: it != null,
      label: lines?.title ?? context.l10n.cardLoading,
      child: row,
    );
  }
}
