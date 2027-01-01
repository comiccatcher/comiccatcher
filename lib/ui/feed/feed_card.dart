// A catalog's cards: its items adapted to the one card painter
// (components/book_card.dart), as Python's FeedCardDelegate fills a
// CardConfig for BaseCardDelegate.
//
// port: ui/components/feed_card_delegate.py

import 'package:material_ui/material_ui.dart';

import '../../core/feed/feed_page.dart';
import '../../data/images/cover_cache.dart';
import '../components/book_card.dart';
import 'cover_image.dart';
import 'feed_icon.dart';
import '../../data/reader/catalog_books.dart' show catalogBookTitle;

export '../components/book_card.dart';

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

  /// The catalog's Label Focus is Series: the title led by the book's
  /// series and number where the title doesn't name them.
  final bool seriesFirst;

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
    this.seriesFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    final it = item;
    final loading = it == null || it.type == ItemType.empty;
    final coverUrl = it?.coverUrl;
    return BookCard(
      title: loading ? null : catalogBookTitle(it, seriesFirst: seriesFirst),
      metrics: metrics,
      colors: colors,
      isFolder: it?.type == ItemType.folder,
      cover: coverUrl == null || coverUrl.isEmpty
          ? null
          : (placeholder) => CoverImage(
                url: coverUrl,
                cache: covers,
                displayWidth: metrics.width - metrics.boxInsets.horizontal,
                placeholder: placeholder,
              ),
      branding: (size, color) => FeedIconImage(url: brandingUrl, size: size, fallbackColor: color),
      onTap: onTap,
      onMenu: onMenu,
      atCursor: atCursor,
      selected: selected,
    );
  }
}
