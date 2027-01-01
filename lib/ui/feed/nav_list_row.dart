// A catalog's navigation as a list (its Layout: Mixed or Lists): each link
// a row of one joined card, as Settings draws its groups. The list may be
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

/// The widest a list grows: about a landscape tablet's width, so a tablet
/// is filled; a wide window keeps a margin (a row's end stays near its
/// title).
const double kListMaxWidth = 1100;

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
    final it = item;
    final count = it == null ? null : navItemCount(it);
    final secondary = colors['content_secondary'];
    final image = s(kNavRowImage);
    final cover = it?.coverUrl;
    return ListRowCard(
      first: first,
      last: last,
      colors: colors,
      atCursor: atCursor,
      onTap: onTap,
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
    );
  }
}

/// A list's row: its slice of one joined card (rounded at the top for the
/// [first] row, at the bottom for the [last]), [child] inside its side
/// padding. The row's full height whatever it holds (a loading row too:
/// the card stays joined), and at most the list's width, at the left.
/// [onMenu]: a right-click, or a long press on touch, given where (global)
/// the pointer went down.
class ListRowCard extends StatefulWidget {
  final bool first;
  final bool last;
  final Map<String, Color> colors;

  /// The keyboard cursor is on it: an accent ring.
  final bool atCursor;
  final VoidCallback? onTap;
  final void Function(Offset at)? onMenu;
  final Widget child;

  const ListRowCard({
    super.key,
    required this.first,
    required this.last,
    required this.colors,
    required this.child,
    this.atCursor = false,
    this.onTap,
    this.onMenu,
  });

  @override
  State<ListRowCard> createState() => _ListRowCardState();
}

class _ListRowCardState extends State<ListRowCard> {
  /// Where the last pointer went down (global).
  Offset _down = Offset.zero;

  @override
  Widget build(BuildContext context) {
    double s(double v) => UIConstants.s(v);
    final corner = Radius.circular(s(kSettingsCardRadius));
    final shape =
        BorderRadius.vertical(top: widget.first ? corner : Radius.zero, bottom: widget.last ? corner : Radius.zero);
    final colors = widget.colors;
    final onMenu = widget.onMenu;
    void menu() => onMenu?.call(_down);
    return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Flexible(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: s(kListMaxWidth)),
          child: Material(
            color: colors['card_bg'],
            shape: RoundedRectangleBorder(borderRadius: shape, side: cardOutline(colors, atCursor: widget.atCursor)),
            clipBehavior: Clip.antiAlias,
            child: Listener(
              onPointerDown: (e) => _down = e.position,
              child: InkWell(
                onTap: widget.onTap,
                onSecondaryTap: onMenu == null ? null : menu,
                onLongPress: onMenu == null ? null : menu,
                child: Padding(padding: EdgeInsets.symmetric(horizontal: s(kNavRowSide)), child: widget.child),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}
