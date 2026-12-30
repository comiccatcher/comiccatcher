// One visit to a catalog: the header text above its browser and detail
// pages, and the breadcrumb trail of the pages opened on the way.
//
// The trail is the tab navigator's own page stack: each page is pushed with
// its ancestors' crumbs and adds its own, so the crumbs and the back button
// always agree. Jumping to a crumb pops back to that page, which keeps its
// state (scroll position, page).
//
// port: ui/app_layout.py (update_header, on_jump_to_history,
//       _on_server_pill_clicked) and the breadcrumb_* styles in
//       ui/theme_manager.py

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../core/feed/feed_navigation.dart';
import '../../core/platform/app_mode.dart';
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../components/app_icon.dart';
import '../style/ui_constants.dart';
import 'feed_icon.dart';
import '../style/window_size.dart';

/// Python FONT_SIZE_BREADCRUMB.
const double kCrumbFontSize = 13;

/// Python breadcrumb FlowLayout spacing (SECTION_HEADER_SPACING + 3).
const double kCrumbSpacing = 8;

/// Python: gap between a crumb's icon and its title.
const double kCrumbIconGap = 5;

/// Python: a crumb's icon, and the larger home icon.
const double kCrumbIconSize = 16;
const double kCrumbHomeIconSize = 18;

/// The line under the crumb row.
const double kPathBarRuleWidth = 1;

/// Python LAYOUT_MARGIN_DEFAULT: the crumb row's side margins.
const double kCrumbRowMargin = 10;

/// Python: the crumb row's top and bottom margin.
const double kCrumbRowMarginV = 4;

/// Python header: the catalog icon in the header, and the gap to its name;
/// smaller in the compact layout.
const double kHeaderFeedIconSize = 24;
const double kHeaderFeedIconGap = 10;
const double kCompactHeaderFeedIconSize = 18;
const double kCompactHeaderFeedIconGap = 6;

/// Python: the page's title after the catalog name is drawn at 70% opacity.
const double kHeaderDetailOpacity = 0.7;

const String kCrumbSeparator = '>';
const String kCrumbHomeIcon = 'home';

/// Python: the title of the start link's page when the header opens it.
const String kStartCrumbTitle = 'Home';

/// Python: a filter choice's crumb icon, and its title "Group:Option".
const String kCrumbIconFilter = 'filter';
String facetCrumbTitle(String group, String option) => '$group:$option';

/// The breadcrumb row shows: as switched in View options > Show path bar;
/// until then on in Desktop mode, off in Touch mode (not in Python).
bool showBreadcrumbs(WidgetRef ref) =>
    ref.watch(settingsProvider).showPathBar ?? ref.watch(appModeProvider) == AppMode.desktop;

/// One step of the trail.
class Crumb {
  final String title;

  /// An [AppIcon] name shown before the title (Python history "icon").
  final String? icon;

  /// The page's route, to jump back to.
  final Route<dynamic> route;

  /// A browser page's feed URL, and how to reload it from the server.
  final String? url;
  final VoidCallback? reload;

  const Crumb({required this.title, required this.route, this.icon, this.url, this.reload});
}

/// What a page passes to the pages it opens.
class BrowseTrail {
  /// Every page up to and including the one passing it.
  final List<Crumb> crumbs;

  /// The last browser page's "Title | Subtitle" (Python browser_title):
  /// a detail page keeps the header of the page it was opened from.
  final String browserTitle;

  /// The last browser page's "start" link (Python _last_raw_feed's).
  final String? startUrl;

  const BrowseTrail({required this.crumbs, required this.browserTitle, this.startUrl});

  /// This trail followed by [crumb], keeping the last browser page's data.
  BrowseTrail then(Crumb crumb) =>
      BrowseTrail(crumbs: [...crumbs, crumb], browserTitle: browserTitle, startUrl: startUrl);

  /// Only the catalog's first page, keeping the last browser page's data.
  BrowseTrail get first => BrowseTrail(crumbs: [crumbs.first], browserTitle: browserTitle, startUrl: startUrl);
}

/// Makes a page's trail available to the widgets inside it that open
/// further pages.
class BrowseScope extends InheritedWidget {
  final BrowseTrail trail;

  const BrowseScope({super.key, required this.trail, required super.child});

  static BrowseTrail? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BrowseScope>()?.trail;

  @override
  bool updateShouldNotify(BrowseScope old) => !identical(old.trail, trail);
}

/// Python browser_title: the page title, with " | subtitle" when given.
String browserTitleOf(String? title, String? subtitle) =>
    (subtitle != null && subtitle.isNotEmpty) ? '${title ?? ''} | $subtitle' : (title ?? '');

/// Python update_header: what follows "Catalog : ", or null when the page
/// title adds nothing (empty, or the catalog's own name).
String? headerDetail(String catalogName, String browserTitle) =>
    browserTitle.isEmpty || browserTitle == catalogName ? null : browserTitle;

/// Pops back to [route], dropping the pages after it (Python
/// on_jump_to_history truncating forward history).
void jumpToCrumb(BuildContext context, Route<dynamic> route) =>
    Navigator.of(context).popUntil((r) => r == route);

/// Opens a catalog's "start" page, reloaded, after the pages in [from].
typedef StartRoute = Route<dynamic> Function(String url, BrowseTrail from);

/// Python _on_server_pill_clicked: back to the catalog's first page,
/// dropping the path; then the feed's "start" link when it is not that
/// page (its route from [startRoute]), else the first page reloaded from
/// the server. The reload matters: it is how a server that keeps state
/// between requests (Codex's remembered search terms) is reset.
void goCatalogHome(BuildContext context, BrowseTrail trail, StartRoute? startRoute) {
  final home = trail.crumbs.first;
  final start = trail.startUrl;
  final navigator = Navigator.of(context);
  navigator.popUntil((r) => r == home.route);
  if (start != null && startRoute != null && !sameFeedUrl(start, home.url)) {
    navigator.push(startRoute(start, trail.first));
    return;
  }
  home.reload?.call();
}

/// The header: catalog icon, its name, and the page's title after it in a
/// lighter style. [onTap]: Python's server pill click ([goCatalogHome]).
class CatalogHeaderTitle extends StatelessWidget {
  final Feed feed;
  final String browserTitle;
  final VoidCallback? onTap;

  const CatalogHeaderTitle({super.key, required this.feed, required this.browserTitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    final detail = headerDetail(feed.name, browserTitle);
    final base = DefaultTextStyle.of(context).style;
    final compact = WindowSizeClass.of(context).isCompact;
    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FeedIcon(feed: feed, size: UIConstants.s(compact ? kCompactHeaderFeedIconSize : kHeaderFeedIconSize)),
        SizedBox(width: UIConstants.s(compact ? kCompactHeaderFeedIconGap : kHeaderFeedIconGap)),
        Flexible(
          child: Text.rich(
            key: const Key('catalog-header'),
            TextSpan(children: [
              TextSpan(text: feed.name),
              if (detail != null)
                TextSpan(
                  text: ' : $detail',
                  style: TextStyle(
                    fontWeight: FontWeight.normal,
                    color: (base.color ?? Theme.of(context).colorScheme.onSurface).withValues(alpha: kHeaderDetailOpacity),
                  ),
                ),
            ]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    final tap = onTap;
    if (tap == null) return title;
    return Tooltip(
      message: context.l10n.crumbBackHome,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: tap, child: title),
      ),
    );
  }
}

/// The breadcrumb row: the start (Home or Search), then each page's title;
/// earlier ones jump back. (Python ends the row with its refresh button;
/// here that is in the header.)
class BreadcrumbBar extends StatelessWidget {
  final List<Crumb> crumbs;
  final Map<String, Color> colors;

  const BreadcrumbBar({super.key, required this.crumbs, required this.colors});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final active = TextStyle(fontSize: s(kCrumbFontSize), fontWeight: FontWeight.bold, color: colors['brand_primary']);
    final sep = Text(kCrumbSeparator,
        style: TextStyle(fontSize: s(kCrumbFontSize), fontWeight: FontWeight.bold, color: colors['content_secondary']));
    final last = crumbs.length - 1;
    // Python ThemeManager.get_icon's default: every crumb icon in the text
    // colour, current or not.
    final iconColor = colors['content_primary'];

    final items = <Widget>[];
    for (var i = 0; i < crumbs.length; i++) {
      final c = crumbs[i];
      final current = i == last;
      if (i == 0) {
        // Python: the tree's start, Home (Browse) or Search, as its crumb
        // names it (a crumb without an icon is Browse's).
        final icon = AppIcon(c.icon ?? kCrumbHomeIcon, size: s(kCrumbHomeIconSize), color: iconColor);
        items.add(current
            ? Row(mainAxisSize: MainAxisSize.min, children: [
                icon,
                SizedBox(width: s(kCrumbIconGap)),
                Text(c.icon == null ? context.l10n.crumbHome : c.title, style: active),
              ])
            : _Jump(tooltip: context.l10n.crumbJumpStart, onTap: () => jumpToCrumb(context, c.route), child: icon));
      } else {
        items.add(Row(mainAxisSize: MainAxisSize.min, children: [
          if (c.icon != null) ...[
            AppIcon(c.icon!, size: s(kCrumbIconSize), color: iconColor),
            SizedBox(width: s(kCrumbIconGap)),
          ],
          current
              ? Text(c.title, style: active)
              : _DimCrumb(title: c.title, colors: colors, onTap: () => jumpToCrumb(context, c.route)),
        ]));
      }
      if (i < last) items.add(sep);
    }

    // A band of its own, as the selection bar, ruled off from the page.
    return Container(
      decoration: BoxDecoration(
        color: colors['bg_header'],
        border: Border(bottom: BorderSide(color: colors['layout_divider']!, width: s(kPathBarRuleWidth))),
      ),
      padding: EdgeInsets.symmetric(horizontal: s(kCrumbRowMargin), vertical: s(kCrumbRowMarginV)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              key: const Key('breadcrumbs'),
              spacing: s(kCrumbSpacing),
              runSpacing: s(kCrumbIconGap),
              crossAxisAlignment: WrapCrossAlignment.center,
              children: items,
            ),
          ),
        ],
      ),
    );
  }
}

class _Jump extends StatelessWidget {
  final String tooltip;
  final VoidCallback onTap;
  final Widget child;
  const _Jump({required this.tooltip, required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: MouseRegion(cursor: SystemMouseCursors.click, child: GestureDetector(onTap: onTap, child: child)),
      );
}

/// Python breadcrumb_dim: secondary colour; primary and underlined on hover.
class _DimCrumb extends StatefulWidget {
  final String title;
  final Map<String, Color> colors;
  final VoidCallback onTap;
  const _DimCrumb({required this.title, required this.colors, required this.onTap});

  @override
  State<_DimCrumb> createState() => _DimCrumbState();
}

class _DimCrumbState extends State<_DimCrumb> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: Text(
            widget.title,
            style: TextStyle(
              fontSize: UIConstants.s(kCrumbFontSize),
              color: widget.colors[_hover ? 'content_primary' : 'content_secondary'],
              decoration: _hover ? TextDecoration.underline : null,
            ),
          ),
        ),
      );
}
