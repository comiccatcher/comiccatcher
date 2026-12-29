// A catalog's Search tab, first page: the search box, and the catalog's
// recent searches (History) and pinned ones (Favorites). A search's results
// open after it, in the Search tab.
//
// port: ui/views/search_root.py (SearchRootView, SearchItemWidget) and
//       ui/app_layout.py (_execute_search, _on_pin_search, _on_remove_search,
//       _on_clear_search)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n.dart';
import '../../core/feed/search_url.dart';
import '../../core/platform/app_mode.dart';
import '../../data/local/database.dart';
import '../../data/providers.dart';
import '../components/app_icon.dart';
import '../components/help_popover.dart';
import '../components/confirm_dialog.dart';
import '../feed/browse_trail.dart';
import '../feed/feed_space.dart';
import '../keys/tv_focus.dart';
import '../keys/view_help.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import '../style/window_size.dart';
import '../components/downloads_button.dart';

/// Python's texts.
const String kSearchPageTitle = 'Search Catalog';
const String kSearchHint = 'Enter search query...';
const String kSearchButtonLabel = 'Search';
const String kHistoryTitle = '🕒 History';
const String kFavoritesTitle = '⭐ Favorites';
const String kClearHistoryLabel = 'Clear History';
const String kSearchUnsupported = 'Search is not supported by this catalog.';
const String kPinTooltip = 'Pin to favorites';
const String kRemoveTooltip = 'Remove';

/// Python: the page's margins and spacing, the input's height (the search
/// button's too), and the gap between History and Favorites.
const double kSearchPageMarginH = 60;
const double kSearchPageMarginV = 40;
const double kSearchPageSpacing = 20;
const double kSearchInputHeight = 45;
const double kSearchListsGap = 40;

/// Python SEARCH_ITEM_HEIGHT, its side margins, and its buttons. The text is
/// the tabs' size: Python's (FONT_SIZE_BADGE, 11) reads too small in a list
/// on a phone.
const double kSearchItemHeight = 40;
const double kSearchItemMarginH = 10;
const double kSearchItemFontSize = 13;
const double kSearchItemButtonSize = 24;
const double kSearchItemIconSize = 18;

/// Python SearchRootView get_help_popover_sections.
const List<HelpSection> kSearchHelp = [
  (
    'SEARCH DASHBOARD',
    [
      ('/', 'Focus search box'),
      ('Enter', 'Perform search with selected'),
      ('Down', 'Move from search box to list'),
      ('Up', 'Move from list back to search box'),
      ('Left / Right', 'Switch between History and Favorites'),
      ('D', 'Delete selected item'),
      ('P', 'Pin to favorites (History only)'),
    ],
  ),
];

/// The two lists.
enum _List { history, pinned }

/// TV: where in a list's row the D-pad is: the query, its star (History
/// only), its x.
enum _Col { query, pin, remove }

class SearchRootView extends ConsumerStatefulWidget {
  final Feed feed;
  const SearchRootView({super.key, required this.feed});

  @override
  ConsumerState<SearchRootView> createState() => _SearchRootViewState();
}

class _SearchRootViewState extends ConsumerState<SearchRootView> {
  final TextEditingController _input = TextEditingController();
  late final FocusNode _inputFocus = FocusNode(debugLabel: 'search box', onKeyEvent: _onInputKey);
  late final FocusNode _listFocus = FocusNode(debugLabel: 'search lists', onKeyEvent: _onListKey);
  late final FocusNode _buttonFocus = FocusNode(debugLabel: 'search button', onKeyEvent: _onButtonKey);
  late final FocusNode _clearFocus = FocusNode(debugLabel: 'clear history', onKeyEvent: _onClearKey);
  final FocusNode _headerFocus = FocusNode(debugLabel: 'search header');
  List<String> _history = [];
  List<String> _pinned = [];

  /// The list row the keyboard is on (while the lists have focus).
  _List _list = _List.history;
  int _row = 0;

  /// TV: the part of the row the D-pad is on.
  _Col _col = _Col.query;

  bool get _tv => ref.read(appModeProvider) == AppMode.tv;

  @override
  void initState() {
    super.initState();
    // The keyboard's row shows only while the lists have focus.
    _listFocus.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _inputFocus.dispose();
    _listFocus.dispose();
    _buttonFocus.dispose();
    _clearFocus.dispose();
    _headerFocus.dispose();
    super.dispose();
  }

  /// The feed's saved lists (Python update_data; F5 reads them again).
  Future<void> _load() async {
    final lists = await ref.read(databaseProvider).searchListsOf(widget.feed.id);
    if (!mounted) return;
    setState(() {
      _history = lists.history;
      _pinned = lists.pinned;
      _row = _clampedRow(_list);
    });
  }

  /// The keyboard's row, kept within [l].
  int _clampedRow(_List l) => _row.clamp(0, _rows(l).isEmpty ? 0 : _rows(l).length - 1);

  Future<void> _store() =>
      ref.read(databaseProvider).setSearchLists(widget.feed.id, history: _history, pinned: _pinned);

  /// This page's trail: the Search crumb, before its results.
  BrowseTrail get _trail => BrowseTrail(
        crumbs: [Crumb(title: context.l10n.feedSearchTab, icon: kSearchTabIcon, route: ModalRoute.of(context)!)],
        browserTitle: context.l10n.feedSearchTab,
      );

  /// Python _execute_search: the query into History, then its results.
  Future<void> _search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    _input.text = q;
    setState(() => _history = withSearch(_history, q));
    await _store();
    if (!mounted) return;
    final space = FeedSpaceScope.maybeOf(context);
    if (space == null) return;
    if (space.searchTemplate == null) {
      await _unsupported();
      return;
    }
    space.openSearch(context, q, _trail);
  }

  /// Python: QMessageBox.warning(self, "Search", ...).
  Future<void> _unsupported() {
    final colors = ref.read(themeProvider).colors;
    return messageDialog(context, colors: colors, title: kSearchButtonLabel, message: kSearchUnsupported);
  }

  void _togglePin(String query) {
    setState(() => _pinned = withPinToggled(_pinned, query));
    _store();
  }

  void _remove(String query, _List from) {
    setState(() {
      if (from == _List.pinned) {
        _pinned = [..._pinned.where((q) => q != query)];
      } else {
        _history = [..._history.where((q) => q != query)];
      }
      _row = _clampedRow(from);
    });
    if (_rows(from).isEmpty) _toInput();
    _store();
  }

  void _clearHistory() {
    setState(() => _history = []);
    _store();
  }

  List<String> _rows(_List l) => l == _List.history ? _history : _pinned;

  // ---- Keys (Python eventFilter) ----

  void _toInput() {
    _inputFocus.requestFocus();
    _input.selection = TextSelection(baseOffset: 0, extentOffset: _input.text.length);
  }

  /// Onto [l]'s first row, if it has any.
  bool _toList(_List l, {int row = 0}) {
    if (_rows(l).isEmpty) return false;
    setState(() {
      _list = l;
      _row = row.clamp(0, _rows(l).length - 1);
      _col = _Col.query;
    });
    _listFocus.requestFocus();
    return true;
  }

  void _toRail() => TvNav.maybeOf(context)?.toRail();

  KeyEventResult _onInputKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final key = e.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      return _toList(_List.history) || _toList(_List.pinned) ? KeyEventResult.handled : KeyEventResult.ignored;
    }
    // TV: the arrows leave the box (a remote has no use for its caret).
    if (!_tv) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.arrowRight) {
      _buttonFocus.requestFocus();
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _toRail();
    } else if (key == LogicalKeyboardKey.arrowUp) {
      TvHeader.enter(_headerFocus);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// TV: the search button, right of the box.
  KeyEventResult _onButtonKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent || !_tv) return KeyEventResult.ignored;
    final key = e.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _inputFocus.requestFocus();
    } else if (key == LogicalKeyboardKey.arrowUp) {
      TvHeader.enter(_headerFocus);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      if (!_toList(_List.history)) _toList(_List.pinned);
    } else if (key != LogicalKeyboardKey.arrowRight) {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// TV: Clear History, below History's last row.
  KeyEventResult _onClearKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent || !_tv) return KeyEventResult.ignored;
    final key = e.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp) {
      if (!_toList(_List.history, row: _history.length - 1)) _toInput();
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      _toRail();
    } else if (key != LogicalKeyboardKey.arrowDown && key != LogicalKeyboardKey.arrowRight) {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// TV: a row's parts, left to right.
  List<_Col> _cols(_List l) => [_Col.query, if (l == _List.history) _Col.pin, _Col.remove];

  /// TV: Left / Right along a row's parts, over to Favorites (from
  /// History's last part) and back, and out to the rail.
  void _tvAlong(int step) {
    final cols = _cols(_list);
    final to = cols.indexOf(_col) + step;
    if (to >= 0 && to < cols.length) {
      setState(() => _col = cols[to]);
    } else if (step > 0 && _list == _List.history) {
      _toList(_List.pinned, row: _row);
    } else if (step < 0 && _list == _List.pinned) {
      if (_toList(_List.history, row: _row)) setState(() => _col = _cols(_List.history).last);
    } else if (step < 0) {
      _toRail();
    }
  }

  KeyEventResult _onListKey(FocusNode node, KeyEvent e) {
    // Not Clear History's, inside.
    if (e is KeyUpEvent || !node.hasPrimaryFocus) return KeyEventResult.ignored;
    final rows = _rows(_list);
    if (rows.isEmpty) return KeyEventResult.ignored;
    final query = rows[_row.clamp(0, rows.length - 1)];
    final key = e.logicalKey;
    // Enter, and a remote's Select (TV: on the part of the row it's on).
    if (kTvActivateKeys.contains(key)) {
      if (e is! KeyDownEvent) return KeyEventResult.handled;
      switch (_tv ? _col : _Col.query) {
        case _Col.query:
          _search(query);
        case _Col.pin:
          _togglePin(query);
        case _Col.remove:
          _remove(query, _list);
      }
    } else if (_tv && (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight)) {
      _tvAlong(key == LogicalKeyboardKey.arrowRight ? 1 : -1);
    } else if (_tv && key == LogicalKeyboardKey.arrowDown && _row >= rows.length - 1) {
      if (_list == _List.history && _history.isNotEmpty) _clearFocus.requestFocus();
    } else if (key == LogicalKeyboardKey.keyD) {
      _remove(query, _list);
    } else if (key == LogicalKeyboardKey.keyP && _list == _List.history) {
      _togglePin(query);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      if (_row <= 0) {
        _toInput();
      } else {
        setState(() => _row--);
      }
    } else if (key == LogicalKeyboardKey.arrowDown) {
      if (_row < rows.length - 1) setState(() => _row++);
    } else if (key == LogicalKeyboardKey.arrowRight && _list == _List.history) {
      _toList(_List.pinned);
    } else if (key == LogicalKeyboardKey.arrowLeft && _list == _List.pinned) {
      _toList(_List.history);
    } else if (key == LogicalKeyboardKey.slash) {
      _toInput();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => ViewHelp(
        title: 'Search Dashboard',
        sections: kSearchHelp,
        onBack: () => goBack(context),
        // Python on_manual_refresh: the search root's lists again.
        onRefresh: _load,
        child: _buildView(context),
      );

  Widget _buildView(BuildContext context) {
    final colors = ref.watch(themeProvider).colors;
    final s = UIConstants.s;
    final compact = WindowSizeClass.of(context).isCompact;
    final desktop = ref.watch(appModeProvider) != AppMode.touch;
    final margin = compact
        ? EdgeInsets.all(UIConstants.layoutMarginDefault * 2)
        : EdgeInsets.symmetric(horizontal: s(kSearchPageMarginH), vertical: s(kSearchPageMarginV));
    final history = _section(colors, _List.history, kHistoryTitle, trailing: _history.isEmpty
        ? null
        : Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              focusNode: _clearFocus,
              onPressed: _clearHistory,
              child: Text(kClearHistoryLabel, style: TextStyle(color: colors['brand_primary'])),
            ),
          ));
    final favorites = _section(colors, _List.pinned, kFavoritesTitle);
    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: TvHeader(
        node: _headerFocus,
        onExit: _inputFocus.requestFocus,
        enabled: ref.watch(appModeProvider) == AppMode.tv,
        child: AppBar(
        title: CatalogHeaderTitle(
          feed: widget.feed,
          browserTitle: '',
          onTap: () => catalogHeaderTapped(context, _trail, null),
        ),
        leading: feedSpaceLeading(context),
        actions: const [DownloadsButton()],
        backgroundColor: colors['bg_sidebar'],
        foregroundColor: colors['content_primary'],
        elevation: 0,
        bottom: feedSpaceAppBarBottom(context, colors, loading: false),
      )),
      // Python keyPressEvent: / anywhere on the page goes to the box.
      body: Column(children: [
        if (showBreadcrumbs(ref)) BreadcrumbBar(crumbs: _trail.crumbs, colors: colors),
        Expanded(child: Focus(
        onKeyEvent: (node, e) {
          if (e is KeyUpEvent || e.logicalKey != LogicalKeyboardKey.slash || _inputFocus.hasFocus) {
            return KeyEventResult.ignored;
          }
          _toInput();
          return KeyEventResult.handled;
        },
        child: GestureDetector(
        // Python mousePressEvent: a click on the page returns to the box.
        onTap: () => _inputFocus.requestFocus(),
        behavior: HitTestBehavior.translucent,
        child: SingleChildScrollView(
          padding: margin,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                kSearchPageTitle,
                style: TextStyle(fontSize: s(24.0), fontWeight: FontWeight.bold, color: colors['content_primary']),
              ),
              SizedBox(height: s(kSearchPageSpacing)),
              _searchBar(colors, autofocus: desktop),
              SizedBox(height: s(kSearchPageSpacing)),
              Focus(
                focusNode: _listFocus,
                child: compact
                    ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        history,
                        SizedBox(height: s(kSearchPageSpacing)),
                        favorites,
                      ])
                    : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: history),
                        SizedBox(width: s(kSearchListsGap)),
                        Expanded(child: favorites),
                      ]),
              ),
            ],
          ),
        ),
      ),
      )),
      ]),
    );
  }

  Widget _searchBar(Map<String, Color> colors, {required bool autofocus}) {
    final s = UIConstants.s;
    return SizedBox(
      height: s(kSearchInputHeight),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: TextField(
            controller: _input,
            focusNode: _inputFocus,
            autofocus: autofocus,
            textInputAction: TextInputAction.search,
            style: TextStyle(color: colors['content_primary']),
            decoration: InputDecoration(
              hintText: kSearchHint,
              hintStyle: TextStyle(color: colors['content_secondary']),
              filled: true,
              fillColor: colors['bg_item_hover'],
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(s(8.0)), borderSide: BorderSide.none),
              contentPadding: EdgeInsets.symmetric(horizontal: s(16.0)),
            ),
            onSubmitted: _search,
          ),
        ),
        SizedBox(width: UIConstants.layoutMarginDefault),
        // The icon alone: a square as tall as the box.
        SizedBox(
          width: s(kSearchInputHeight),
          child: Tooltip(
            message: kSearchButtonLabel,
            child: ElevatedButton(
              focusNode: _buttonFocus,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors['brand_primary'],
                foregroundColor: colors['text_on_accent'],
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(8.0))),
              ),
              onPressed: () => _search(_input.text),
              child: AppIcon(kSearchTabIcon, color: colors['text_on_accent'], size: s(kSearchItemIconSize)),
            ),
          ),
        ),
      ]),
    );
  }

  /// A list with its title (Python's QGroupBox).
  Widget _section(Map<String, Color> colors, _List l, String title, {Widget? trailing}) {
    final s = UIConstants.s;
    final rows = _rows(l);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: TextStyle(color: colors['content_secondary'], fontWeight: FontWeight.bold, fontSize: s(14.0))),
      SizedBox(height: UIConstants.layoutMarginDefault),
      Container(
        decoration: BoxDecoration(
          color: colors['bg_sidebar'],
          borderRadius: BorderRadius.circular(s(8.0)),
          border: Border.all(color: colors['layout_divider']!),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < rows.length; i++)
            _SearchItem(
              text: rows[i],
              pinned: l == _List.pinned,
              atCursor: _listFocus.hasFocus && _list == l && _row == i,
              // TV: the star or x the D-pad is on, ringed.
              ringed: _tv && _listFocus.hasFocus && _list == l && _row == i ? _col : null,
              colors: colors,
              onTap: () => _search(rows[i]),
              onPin: () => _togglePin(rows[i]),
              onRemove: () => _remove(rows[i], l),
            ),
        ]),
      ),
      ?trailing,
    ]);
  }
}

/// Python SearchItemWidget: the query, a star to pin it (History only), and
/// an x to remove it.
class _SearchItem extends StatelessWidget {
  final String text;
  final bool pinned;
  final bool atCursor;

  /// TV: the part ringed (the star or x the D-pad is on).
  final _Col? ringed;
  final Map<String, Color> colors;
  final VoidCallback onTap;
  final VoidCallback onPin;
  final VoidCallback onRemove;

  const _SearchItem({
    required this.text,
    required this.pinned,
    required this.atCursor,
    this.ringed,
    required this.colors,
    required this.onTap,
    required this.onPin,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final theme = Theme.of(context);
    Widget button(_Col col, String icon, Color? color, String tooltip, VoidCallback onPressed) => IconButton(
          icon: AppIcon(icon, size: s(kSearchItemIconSize), color: color),
          tooltip: tooltip,
          onPressed: onPressed,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(width: s(kSearchItemButtonSize), height: s(kSearchItemButtonSize)),
          style: ringed == col
              ? IconButton.styleFrom(
                  side: BorderSide(color: theme.colorScheme.primary, width: s(kTvFocusRingWidth)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s(kTvFocusRingRadius))))
              : null,
        );
    return Material(
      color: atCursor ? colors['bg_item_hover'] : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: s(kSearchItemHeight),
          padding: EdgeInsets.symmetric(horizontal: s(kSearchItemMarginH)),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors['layout_divider']!, width: s(1.0))),
          ),
          child: Row(children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: colors['content_primary'], fontSize: s(kSearchItemFontSize)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!pinned) button(_Col.pin, 'star', colors['status_favorite'], kPinTooltip, onPin),
            SizedBox(width: s(kSearchItemMarginH)),
            button(_Col.remove, 'close', colors['content_secondary'], kRemoveTooltip, onRemove),
          ]),
        ),
      ),
    );
  }
}
