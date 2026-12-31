// An OPDS 2 catalog's navigation as a list (the view option): each link a
// row of one joined card, as Settings draws its groups. The list may be
// long and built lazily, so each row draws its own slice of the card:
// rounded at the top for the first row, at the bottom for the last.

import 'package:material_ui/material_ui.dart';

import '../../core/feed/feed_page.dart';
import '../../core/opds/coerce.dart' show asInt;
import '../../data/images/cover_cache.dart';
import '../components/book_card.dart' show cardOutline;
import '../components/settings_panel.dart' show kSettingsCardRadius;
import '../style/ui_constants.dart';
import 'cover_image.dart';
import 'feed_icon.dart';

/// Sizes (before UI scaling).
const double kNavRowHeight = 56;
const double kNavRowImage = 32;
const double kNavRowSide = 16;
const double kNavRowGap = 12;
const double kNavRowFont = 15;
const double kNavRowSmallFont = 12;

/// The space below a list, before the next section.
const double kNavListBottomGap = 16;

/// The widest a list grows (a wide window keeps it readable).
const double kNavListMaxWidth = 760;

/// A navigation link's item count, if the feed gives one (its OPDS 2 link
/// properties).
int? navItemCount(FeedItem item) => asInt(item.rawLink?.properties?['numberOfItems']);

class NavListRow extends StatelessWidget {
  /// The link, or null while its page is loading.
  final FeedItem? item;

  /// Its place in the list: the card's rounded ends.
  final bool first;
  final bool last;
  final CoverCache covers;
  final Map<String, Color> colors;

  /// The catalog's icon, at the left of a link with no image of its own.
  final String? brandingUrl;
  final VoidCallback? onTap;

  /// The keyboard cursor is on it: an accent ring.
  final bool atCursor;

  const NavListRow({
    super.key,
    required this.item,
    required this.first,
    required this.last,
    required this.covers,
    required this.colors,
    this.brandingUrl,
    this.onTap,
    this.atCursor = false,
  });

  @override
  Widget build(BuildContext context) {
    double s(double v) => UIConstants.s(v);
    final corner = Radius.circular(s(kSettingsCardRadius));
    final shape = BorderRadius.vertical(top: first ? corner : Radius.zero, bottom: last ? corner : Radius.zero);
    final it = item;
    final count = it == null ? null : navItemCount(it);
    final secondary = colors['content_secondary'];
    final image = s(kNavRowImage);
    final cover = it?.coverUrl;
    // The row's full height whatever it holds (a loading row too: the
    // card stays joined), and at most the list's width, at the left.
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Flexible(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: s(kNavListMaxWidth)),
          child: Material(
            color: colors['card_bg'],
            shape: RoundedRectangleBorder(borderRadius: shape, side: cardOutline(colors, atCursor: atCursor)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: s(kNavRowSide)),
                child: Row(children: [
                  SizedBox.square(
                    dimension: image,
                    child: cover == null || cover.isEmpty
                        ? FeedIconImage(url: brandingUrl, size: image, fallbackColor: secondary ?? Colors.grey)
                        : CoverImage(url: cover, cache: covers, displayWidth: image, placeholder: const SizedBox.shrink()),
                  ),
                  SizedBox(width: s(kNavRowGap)),
                  Expanded(
                    child: it == null
                        ? const SizedBox.shrink()
                        : Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(it.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: colors['content_primary'], fontSize: s(kNavRowFont))),
                            if (it.subtitle case final sub? when sub.isNotEmpty)
                              Text(sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: secondary, fontSize: s(kNavRowSmallFont))),
                          ]),
                  ),
                  if (count != null)
                    Padding(
                      padding: EdgeInsets.only(left: s(kNavRowGap)),
                      child: Text('$count', style: TextStyle(color: secondary, fontSize: s(kNavRowSmallFont))),
                    ),
                  Icon(Icons.chevron_right, color: secondary, size: s(20)),
                ]),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}
