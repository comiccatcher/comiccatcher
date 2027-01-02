import 'dart:async';
import 'dart:io';

import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../l10n/l10n.dart';
import '../keys/menu_back.dart';
import '../keys/tv_focus.dart';
import '../components/page_address.dart' show IconInText, kIconMark, kTvPageIcon;
import 'tv_setup_screen.dart';
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/feed/connection_test.dart';
import '../../data/feed/feed_save.dart';
import '../../data/feed/python_import.dart';
import 'package:path/path.dart' as p;
import '../../data/images/image_providers.dart';
import '../../data/opds/opds_http.dart';
import '../../core/util/header_lines.dart';
import '../../data/feed/feed_session.dart' show kPagingModePaged, kPagingModeScrolled;
import '../components/connection_test_dialog.dart';
import '../feed/feed_icon.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../components/confirm_dialog.dart';
import '../feed/feed_space.dart';
import '../components/tab_navigator.dart';
import '../window_title.dart' show kCatalogsSection;
import '../../utils/logger.dart';
import '../keys/view_help.dart';
import '../style/header_theme.dart';
import '../components/downloads_button.dart';
import '../../core/platform/app_mode.dart';
import '../../core/feed/catalog_address.dart';
import '../feed/feed_card.dart' show cardOutline;
import '../components/help_popover.dart';
import '../components/opds_badge.dart';

final _logger = getLogger('nav');

class FeedsTab extends ConsumerStatefulWidget {
  const FeedsTab({super.key});

  @override
  ConsumerState<FeedsTab> createState() => _FeedsTabState();
}

class _FeedsTabState extends ConsumerState<FeedsTab> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreLastFeed();
    });
  }

  /// The catalog to open at start: Settings > Startup Screen's, or with
  /// Last Visited the one open when the app was left. One since removed:
  /// the list.
  Future<void> _restoreLastFeed() async {
    final settings = ref.read(settingsProvider);
    final id = startFeedId(settings.startScreen) ??
        (settings.startScreen == kStartLastVisited ? settings.lastFeedId : '');
    if (id.isNotEmpty) {
      final db = ref.read(databaseProvider);
      final feed = await db.getFeedById(id);
      if (feed != null && mounted) {
        _navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (context) => FeedSpace(feed: feed)),
        ).then((_) {
          if (mounted) {
            ref.read(settingsProvider.notifier).setLastFeedId('');
            _logger.fine('[browser] Returned to catalog list.');
          }
        });
      }
    } else {
      _logger.fine('[browser] Loaded catalog list.');
    }
  }

  @override
  Widget build(BuildContext context) {
    // The start catalog removed (here, from another device, a wipe): the
    // start is the catalog list.
    ref.listen(feedsStreamProvider, (_, next) {
      final id = startFeedId(ref.read(settingsProvider).startScreen);
      final feeds = next.value;
      if (id != null && feeds != null && !feeds.any((f) => f.id == id)) {
        ref.read(settingsProvider.notifier).setStartScreen(kStartCatalogs);
      }
    });
    return TabNavigator(
      section: kCatalogsSection,
      navigatorKey: _navigatorKey,
      first: (context) => const FeedsListScreen(),
    );
  }
}

/// The feed dialog (Python FeedEditDialog): its width and the gap between
/// its two groups, the connection (Python's fields) and the browsing
/// settings (not in Python's dialog).
const double kFeedDialogWidth = 500;
const double kFeedSectionGap = 20;

/// Python FeedListView get_help_popover_sections.
List<HelpSection> feedListHelp(AppLocalizations l) => [
      (
        l.catalogsHelpSection,
        [
          (l.keyArrows, l.catalogsHelpNavigate),
          ('Enter', l.catalogsHelpOpen),
          ('A', l.catalogsHelpAdd),
        ],
      ),
    ];

class FeedsListScreen extends ConsumerStatefulWidget {
  const FeedsListScreen({super.key});

  @override
  ConsumerState<FeedsListScreen> createState() => _FeedsListScreenState();
}

/// The feed list, and its keys (Python FeedListView eventFilter and
/// keyPressEvent): Up / Down and Page Up / Down move the current feed
/// (marked in desktop mode once they have, as the catalog's cards: a
/// pointer's press or scroll hides it again), Enter
/// opens it, A adds a feed. In TV mode Left goes to the side rail.
class _FeedsListScreenState extends ConsumerState<FeedsListScreen> {
  final ScrollController _scroll = ScrollController();

  /// The list's keys. In TV mode the current feed is marked only while the
  /// D-pad is on the list (not on the rail).
  final FocusNode _focus = FocusNode(debugLabel: 'feed list');

  /// TV mode: the header's buttons, Up from the first catalog.
  final FocusNode _headerFocus = FocusNode(debugLabel: 'feed list header');

  /// Desktop mode: the keys have moved the current feed since the pointer
  /// was last used, so it is marked.
  bool _keyed = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (ref.read(appModeProvider) == AppMode.tv) setState(() {});
  }

  /// The current feed's place in the list (Python setCurrentRow(0)).
  int _current = 0;

  /// The feeds as last shown, and their cards (to bring one into view).
  List<Feed> _feeds = const [];
  final Map<String, GlobalKey> _cardKeys = {};

  /// Each catalog's Edit / Delete menu, so the keys can open it (TV: a
  /// held Select).
  final Map<String, MenuController> _menus = {};

  /// TV: the open menu's Delete, which the remote starts on (Edit is
  /// greyed: its dialog is the QR setup's job).
  final FocusNode _menuDelete = FocusNode(debugLabel: 'catalog menu delete');

  /// TV: Select is down on the current catalog, and whether it has been
  /// held (its menu shown): a tap opens it on release.
  bool _selectDown = false;
  bool _selectHeld = false;

  @override
  void dispose() {
    _scroll.dispose();
    _focus.dispose();
    _headerFocus.dispose();
    _menuDelete.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ViewHelp(
        title: context.l10n.catalogsHelpTitle,
        sections: feedListHelp(context.l10n),
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: (_, event) => _onKey(event),
          child: _buildView(context, ref),
        ),
      );

  KeyEventResult _onKey(KeyEvent event) {
    // A catalog's menu is open: its keys pass the list on their way up (a
    // menu's focus hangs under the widget it opened from), and are the
    // menu's.
    if (_menus.values.any((m) => m.isOpen)) return KeyEventResult.ignored;
    final tv = ref.read(appModeProvider) == AppMode.tv;
    if (tv && kTvActivateKeys.contains(event.logicalKey) && _feeds.isNotEmpty) return _onTvSelect(event);
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;
    final hw = HardwareKeyboard.instance;
    if (hw.isControlPressed || hw.isAltPressed || hw.isShiftPressed || hw.isMetaPressed) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      final nav = TvNav.maybeOf(context);
      if (nav == null) return KeyEventResult.ignored;
      nav.toRail();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyA) {
      if (event is KeyDownEvent) _showFeedDialog(context, ref, null);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp && _current == 0 && ref.read(appModeProvider) == AppMode.tv) {
      TvHeader.enter(_headerFocus);
      return KeyEventResult.handled;
    }
    if (_feeds.isEmpty) return KeyEventResult.ignored;
    // Enter, and a remote's Select (the same set: it holds Enter's keys).
    if (kTvActivateKeys.contains(key)) {
      if (event is KeyDownEvent) _openFeed(context, _feeds[_current.clamp(0, _feeds.length - 1)]);
      return KeyEventResult.handled;
    }
    final step = switch (key) {
      LogicalKeyboardKey.arrowDown => 1,
      LogicalKeyboardKey.arrowUp => -1,
      LogicalKeyboardKey.pageDown => _rowsPerPage(),
      LogicalKeyboardKey.pageUp => -_rowsPerPage(),
      _ => 0,
    };
    if (step == 0) return KeyEventResult.ignored;
    _moveTo(_current + step);
    return KeyEventResult.handled;
  }

  /// How many feeds a page shows (Qt's Page Up / Down step), at least one.
  int _rowsPerPage() {
    final card = _cardKeys[_feeds[_current.clamp(0, _feeds.length - 1)].id]?.currentContext?.size?.height;
    if (card == null || card <= 0 || !_scroll.hasClients) return 1;
    return (_scroll.position.viewportDimension / card).floor().clamp(1, _feeds.length);
  }

  /// Makes feed [index] current and brings it into view: at the bottom
  /// going down, at the top going up.
  void _moveTo(int index) {
    final down = index > _current;
    setState(() {
      _current = index.clamp(0, _feeds.length - 1);
      _keyed = true;
    });
    _reveal(down);
  }

  /// Brings the current feed into view. A card not built yet (far down a
  /// long list) is first scrolled to where it should be, from the list's
  /// average row, then revealed once built.
  void _reveal(bool down, {bool estimated = false}) {
    final card = _cardKeys[_feeds[_current].id]?.currentContext;
    if (card != null) {
      Scrollable.ensureVisible(card,
          alignmentPolicy:
              down ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd : ScrollPositionAlignmentPolicy.keepVisibleAtStart);
      return;
    }
    if (estimated || !_scroll.hasClients) return;
    final pos = _scroll.position;
    final row = (pos.maxScrollExtent + pos.viewportDimension) / _feeds.length;
    _scroll.jumpTo((_current * row).clamp(pos.minScrollExtent, pos.maxScrollExtent));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reveal(down, estimated: true);
    });
  }

  /// Opens [feed]'s catalog; it is the one reopened at start until left.
  Future<void> _openFeed(BuildContext context, Feed feed) async {
    ref.read(settingsProvider.notifier).setLastFeedId(feed.id);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => FeedSpace(feed: feed)),
    );
    if (context.mounted) {
      ref.read(settingsProvider.notifier).setLastFeedId('');
      _logger.fine('[browser] Returned to catalog list.');
    }
  }

  Widget _buildView(BuildContext context, WidgetRef ref) {
    final feedsAsync = ref.watch(feedsStreamProvider);
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;

    double s(double val) => UIConstants.s(val);

    final tv = ref.watch(appModeProvider) == AppMode.tv;
    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: TvHeader(
        node: _headerFocus,
        onExit: _focus.requestFocus,
        enabled: tv,
        child: AppBar(
        title: Text(
          context.l10n.catalogsTitle,
          style: TextStyle(
            fontSize: headerTitleSize(context),
            color: colors['content_primary'],
          ),
        ),
        actions: [
          // TV mode: typing on a remote is slow; another device's browser
          // does it instead.
          if (tv)
            IconButton(
              icon: Icon(kTvPageIcon, size: headerIconSize(context, 24.0), color: colors['brand_primary']),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const TvSetupScreen())),
              tooltip: context.l10n.tvSetupTitle,
            ),
          const DownloadsButton(),
          // TV mode: no Add, nor a catalog's Edit and Delete menu (their
          // dialog wants typing); the QR setup does both, from another device.
          if (!tv)
          IconButton(
            icon: Icon(
              getIconData('plus'),
              size: headerIconSize(context, 24.0),
              color: colors['brand_primary'],
            ),
            onPressed: () => _showFeedDialog(context, ref, null),
            tooltip: context.l10n.catalogsAdd,
          ),
        ],
      )),
      body: feedsAsync.when(
        data: (feedsList) {
          if (feedsList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(
                    'feeds',
                    size: s(64.0),
                    color: colors['content_secondary'],
                  ),
                  SizedBox(height: s(16.0)),
                  Text(
                    context.l10n.catalogsEmpty,
                    style: TextStyle(
                      fontSize: s(18.0),
                      color: colors['content_primary'],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: s(8.0)),
                  // TV mode has no + button: catalogs come by the QR page.
                  if (tv)
                    IconInText(
                        key: const ValueKey('catalogs-empty-tv-hint'),
                        text: context.l10n.catalogsEmptyTvHint(kIconMark),
                        icon: kTvPageIcon,
                        colors: colors)
                  else
                  Text(
                    context.l10n.catalogsEmptyHint,
                    style: TextStyle(
                      fontSize: s(14.0),
                      color: colors['content_secondary'],
                    ),
                  ),
                  // The Python app's catalogs, when it left some here.
                  if (ref.watch(pythonImportProvider).value case final import?) ...[
                    SizedBox(height: s(24.0)),
                    FilledButton(
                      key: const Key('catalogs-import-python'),
                      onPressed: () => _importPython(context, ref, import, colors),
                      child: Text(context.l10n.catalogsImportOffer),
                    ),
                  ],
                ],
              ),
            );
          }

          _feeds = feedsList;
          final mode = ref.watch(appModeProvider);
          final marked = (mode == AppMode.desktop && _keyed) || (mode == AppMode.tv && _focus.hasPrimaryFocus);
          void unmark() => _keyed ? setState(() => _keyed = false) : null;
          return Listener(
            onPointerDown: (_) => unmark(),
            onPointerSignal: (_) => unmark(),
            child: ListView.separated(
            controller: _scroll,
            padding: EdgeInsets.symmetric(horizontal: s(16.0), vertical: s(12.0)),
            itemCount: feedsList.length,
            separatorBuilder: (context, index) => SizedBox(height: s(8.0)),
            itemBuilder: (context, index) {
              final feed = feedsList[index];
              return KeyedSubtree(
                key: _cardKeys.putIfAbsent(feed.id, GlobalKey.new),
                child: _buildFeedCard(context, ref, feed, s, colors,
                    current: marked && index == _current.clamp(0, feedsList.length - 1),
                    onOpen: () {
                      setState(() => _current = index);
                      _openFeed(context, feed);
                    }),
              );
            },
          ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text(
            context.l10n.catalogsLoadError('$err'),
            style: TextStyle(color: colors['status_danger']),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedCard(
    BuildContext context,
    WidgetRef ref,
    Feed feed,
    double Function(double) s,
    Map<String, Color> colors, {
    required bool current,
    required VoidCallback onOpen,
  }) {
    final tv = ref.watch(appModeProvider) == AppMode.tv;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(s(8.0)),
        // The current feed: the card cursor's accent ring.
        side: current ? cardOutline(colors, atCursor: true) : BorderSide(color: colors['card_border']!, width: s(1.0)),
      ),
      // One quiet button, its menu holding Edit and Delete (not in Python:
      // its main list has none; Edit and Delete are in Settings). On a touch
      // screen a long press on the row opens it too, where pressed.
      child: MenuAnchor(
        controller: _menus.putIfAbsent(feed.id, MenuController.new),
        onOpen: () => MenuBack.instance.opened(_menus[feed.id]!),
        onClose: () => MenuBack.instance.closed(_menus[feed.id]!),
        style: MenuStyle(backgroundColor: WidgetStatePropertyAll(colors['bg_header'])),
        menuChildren: [
          // TV: greyed (its dialog wants typing; the QR setup edits).
          MenuItemButton(
            leadingIcon: AppIcon('sliders', size: s(18.0), color: colors[tv ? 'content_secondary' : 'content_primary']),
            onPressed: tv ? null : () => _showFeedDialog(context, ref, feed),
            child: Text(context.l10n.commonEdit, style: TextStyle(color: colors[tv ? 'content_secondary' : 'content_primary'])),
          ),
          MenuItemButton(
            focusNode: tv ? _menuDelete : null,
            leadingIcon: AppIcon('action_delete', size: s(18.0), color: colors['status_danger']),
            onPressed: () => _confirmDeleteFeed(context, ref, feed, colors),
            child: Text(context.l10n.commonDelete, style: TextStyle(color: colors['status_danger'])),
          ),
        ],
        builder: (context, controller, _) => GestureDetector(
          supportedDevices: const {PointerDeviceKind.touch},
          onLongPressStart: (d) {
            Feedback.forLongPress(context);
            controller.open(position: d.localPosition);
          },
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: s(16.0), vertical: s(8.0)),
            // Python feed_list.py: the catalog's icon at FEED_ICON_SIZE_LARGE.
            leading: FeedIcon(feed: feed, size: UIConstants.feedIconSizeLarge),
            title: Text(
              feed.name,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: s(16.0),
                color: colors['content_primary'],
              ),
            ),
            subtitle: Text(
              catalogServerAddress(feed.url),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: s(13.0),
                color: colors['content_secondary'],
              ),
            ),
            // The kind of feed it answered with last; then its menu (TV:
            // Select held opens it).
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OpdsBadge(kind: feed.feedKind, size: s(kOpdsBadgeSize), colors: colors),
                if (!tv)
                  Builder(
                    builder: (button) => IconButton(
                      tooltip: context.l10n.catalogMenuTooltip,
                      icon: Icon(getIconData('menu'), size: s(20.0), color: colors['content_secondary']),
                      // At the button, not the row's corner (the menu is
                      // the whole row's, for the long press).
                      onPressed: () => controller.isOpen
                          ? controller.close()
                          : controller.open(position: _belowButton(context, button)),
                    ),
                  ),
              ],
            ),
            onTap: onOpen,
          ),
        ),
      ),
    );
  }

  /// TV: Select tapped opens the current catalog (on release); held, it
  /// shows the catalog's menu (a remote has no menu key), the remote on
  /// Delete once Select is let go.
  KeyEventResult _onTvSelect(KeyEvent event) {
    final feed = _feeds[_current.clamp(0, _feeds.length - 1)];
    switch (event) {
      case KeyDownEvent():
        _selectDown = true;
        _selectHeld = false;
      case KeyRepeatEvent():
        if (_selectDown && !_selectHeld) {
          _selectHeld = true;
          _menus[feed.id]?.open();
          afterTvHoldReleased(() => _menuDelete.context == null ? null : _menuDelete.requestFocus());
        }
      case KeyUpEvent():
        if (_selectDown && !_selectHeld) _openFeed(context, feed);
        _selectDown = _selectHeld = false;
    }
    return KeyEventResult.handled;
  }

  /// Where the row's menu opens for its button: just below the button's
  /// left edge, in the row's coordinates ([row]: the menu's anchor). The
  /// menu keeps itself within the window.
  Offset _belowButton(BuildContext row, BuildContext button) {
    final box = button.findRenderObject()! as RenderBox;
    final rowBox = row.findRenderObject()! as RenderBox;
    return rowBox.globalToLocal(box.localToGlobal(box.size.bottomLeft(Offset.zero)));
  }

  void _showFeedDialog(BuildContext context, WidgetRef ref, Feed? existingFeed) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: existingFeed?.name ?? '');
    final urlController = TextEditingController(text: existingFeed?.url ?? '');
    final usernameController = TextEditingController(text: existingFeed?.username ?? '');
    final passwordController = TextEditingController(text: existingFeed?.password ?? '');
    final tokenController = TextEditingController(text: existingFeed?.bearerToken ?? '');
    final apiKeyController = TextEditingController(text: existingFeed?.apiKey ?? '');
    final headersController = TextEditingController(
        text: existingFeed == null ? '' : formatHeaderLines(customHeadersOf(existingFeed)));

    String authType = existingFeed?.authType ?? 'none';
    bool verifySsl = existingFeed?.verifySsl ?? true;
    String pagingMode = existingFeed?.pagingMode ?? 'scrolled';
    bool skipDetailView = existingFeed?.skipDetailView ?? false;
    String labelFocus = existingFeed?.labelFocus ?? kLabelFocusSent;
    String layout = existingFeed?.layout ?? kCatalogLayoutMixed;

    final theme = ref.read(themeProvider);
    final colors = theme.colors;
    double s(double val) => UIConstants.s(val);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        bool isSaving = false;
        bool isTesting = false;
        // The kind of feed a connection test found.
        String? testedKind;
        return StatefulBuilder(
          builder: (context, setState) {
            String? field(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
            // The settings as entered (Python builds a temporary profile).
            FeedAuth enteredAuth() => FeedAuth(
                  authType: authType,
                  username: field(usernameController),
                  password: field(passwordController),
                  bearerToken: field(tokenController),
                  apiKey: field(apiKeyController),
                  verifySsl: verifySsl,
                  customHeaders: parseHeaderLines(headersController.text),
                );
            // Python test_connection / _run_connection_test.
            Future<void> testConnection() async {
              if (!formKey.currentState!.validate()) return;
              setState(() => isTesting = true);
              final auth = enteredAuth();
              final dio = createOpdsDio(auth);
              try {
                final result = await testFeedConnection(dio, urlController.text.trim());
                if (result.kind != null) setState(() => testedKind = result.kind);
                final icon = result.icon;
                if (icon != null) await ref.read(feedIconStoreProvider).store(icon.url, icon.bytes);
                if (context.mounted) await showConnectionTestResult(context, result, colors);
              } finally {
                dio.close();
                if (context.mounted) setState(() => isTesting = false);
              }
            }

            final gap = SizedBox(height: s(12.0));
            final text = TextStyle(color: colors['content_primary'], fontSize: s(14.0));
            Widget input(TextEditingController c, String label,
                    {String? hint, bool obscure = false, int lines = 1, String? Function(String?)? validator}) =>
                TextFormField(
                  controller: c,
                  obscureText: obscure,
                  minLines: lines,
                  maxLines: obscure ? 1 : lines,
                  style: text,
                  decoration: _inputDecoration(label, colors, s).copyWith(
                    hintText: hint,
                    hintStyle: TextStyle(color: colors['content_secondary'], fontSize: s(13.0)),
                  ),
                  validator: validator,
                  enabled: !isSaving,
                );
            // [note]: why it is greyed out ([enabled] false).
            Widget dropdown(String label, String value, Map<String, String> choices, void Function(String) set,
                    {bool enabled = true, String? note}) =>
                DropdownButtonFormField<String>(
                  initialValue: value,
                  style: text,
                  dropdownColor: colors['bg_header'],
                  decoration: _inputDecoration(label, colors, s).copyWith(
                    helperText: enabled ? null : note,
                    helperStyle: TextStyle(color: colors['content_secondary'], fontSize: s(12.0)),
                  ),
                  items: [for (final e in choices.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                  onChanged: isSaving || !enabled ? null : (v) => v == null ? null : setState(() => set(v)),
                );
            // Known to answer with OPDS 1.2 (tested, or from browsing it).
            final opds12 = (testedKind ?? existingFeed?.feedKind) == kFeedKindOpds12;
            Widget checkbox(String label, bool value, void Function(bool) set) => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: colors['brand_primary'],
                  title: Text(label, style: text),
                  value: value,
                  onChanged: isSaving ? null : (v) => v == null ? null : setState(() => set(v)),
                );

            final dialog = AlertDialog(
              backgroundColor: colors['bg_header'],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(s(12.0)),
                side: BorderSide(color: colors['card_border']!, width: s(1.0)),
              ),
              title: Text(
                existingFeed == null ? context.l10n.catalogAddTitle : context.l10n.catalogEditTitle,
                style: TextStyle(
                  fontSize: s(18.0),
                  fontWeight: FontWeight.bold,
                  color: colors['content_primary'],
                ),
              ),
              content: SizedBox(
                width: s(kFeedDialogWidth),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Python's dialog: the address and how to sign in.
                        _sectionTitle(context.l10n.catalogConnection, colors, s),
                        input(nameController, context.l10n.catalogName,
                            validator: (value) => (value == null || value.isEmpty) ? context.l10n.catalogNameRequired : null),
                        gap,
                        input(urlController, context.l10n.catalogUrl,
                            hint: 'http://example.com/opds',
                            validator: (value) {
                              if (value == null || value.isEmpty) return context.l10n.catalogUrlRequired;
                              final uri = Uri.tryParse(value);
                              if (uri == null || !uri.hasScheme) return context.l10n.catalogUrlInvalid;
                              return null;
                            }),
                        gap,
                        dropdown(
                          context.l10n.catalogAuthentication,
                          authType,
                          {
                            kAuthNone: context.l10n.catalogAuthNone,
                            kAuthBasic: context.l10n.catalogAuthBasic,
                            kAuthBearer: context.l10n.catalogAuthBearer,
                            kAuthApiKey: context.l10n.catalogAuthApiKey,
                          },
                          (value) => authType = value,
                        ),
                        if (authType == kAuthBasic) ...[
                          gap,
                          input(usernameController, context.l10n.catalogUsername),
                          gap,
                          input(passwordController, context.l10n.catalogPassword, obscure: true),
                        ],
                        if (authType == kAuthBearer) ...[gap, input(tokenController, context.l10n.catalogToken, obscure: true)],
                        if (authType == kAuthApiKey) ...[gap, input(apiKeyController, context.l10n.catalogAuthApiKey, obscure: true)],
                        Tooltip(
                          message: context.l10n.catalogVerifySslHint,
                          child: checkbox(context.l10n.catalogVerifySsl, verifySsl, (val) => verifySsl = val),
                        ),
                        input(headersController, context.l10n.catalogCustomHeaders,
                            hint: context.l10n.catalogCustomHeadersHint, lines: 3),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            key: const ValueKey('test-connection'),
                            onPressed: isSaving || isTesting ? null : testConnection,
                            icon: AppIcon('refresh', size: s(18.0), color: colors['brand_primary']),
                            label: Text(
                              isTesting ? context.l10n.catalogTesting : context.l10n.catalogTestConnection,
                              style: TextStyle(color: colors['brand_primary'], fontSize: s(14.0)),
                            ),
                          ),
                        ),
                        SizedBox(height: s(kFeedSectionGap)),
                        // Not in Python's dialog: how this catalog is browsed.
                        _sectionTitle(context.l10n.catalogBrowsing, colors, s),
                        dropdown(
                          context.l10n.catalogPagingStyle,
                          pagingMode,
                          {kPagingModeScrolled: context.l10n.catalogPagingScrolled, kPagingModePaged: context.l10n.catalogPagingPaged},
                          (value) => pagingMode = value,
                        ),
                        SizedBox(height: s(12.0)),
                        dropdown(
                          context.l10n.viewLayout,
                          layout,
                          {
                            kCatalogLayoutCards: context.l10n.viewLayoutCards,
                            kCatalogLayoutMixed: context.l10n.viewLayoutMixed,
                            kCatalogLayoutLists: context.l10n.viewLayoutLists,
                          },
                          (value) => layout = value,
                        ),
                        SizedBox(height: s(12.0)),
                        dropdown(
                          context.l10n.libraryLabelFocus,
                          labelFocus,
                          {kLabelFocusSent: context.l10n.catalogLabelAsSent, kLabelFocusSeries: context.l10n.librarySeries},
                          (value) => labelFocus = value,
                          // A 1.2 series has no number to lead with.
                          enabled: !opds12,
                          note: context.l10n.catalogNeedsOpds2,
                        ),
                        checkbox(context.l10n.catalogSkipDetail, skipDetailView, (val) => skipDetailView = val),
                      ],
                    ),
                  ),
                ),
              ),
              // Python: Test Connection on the left of these; here it ends
              // the Connection group, which is all it tests.
              actions: [
                TextButton.icon(
                  onPressed: isSaving ? null : () => Navigator.pop(context),
                  icon: AppIcon('close', size: s(18.0), color: colors['content_secondary']),
                  label: Text(
                    context.l10n.commonCancel,
                    style: TextStyle(color: colors['content_secondary'], fontSize: s(14.0)),
                  ),
                ),
                SizedBox(width: s(8.0)),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors['brand_primary'],
                    foregroundColor: colors['text_on_accent'],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(s(6.0)),
                    ),
                  ),
                  icon: AppIcon(existingFeed == null ? 'plus' : 'action_read', size: s(18.0), color: colors['text_on_accent']),
                  onPressed: isSaving ? null : () async {
                    if (formKey.currentState!.validate()) {
                      setState(() {
                        isSaving = true;
                      });

                      await saveFeed(
                        ref.read(databaseProvider),
                        ref.read(feedIconStoreProvider),
                        FeedDraft(
                          name: nameController.text,
                          url: urlController.text,
                          authType: authType,
                          username: usernameController.text,
                          password: passwordController.text,
                          bearerToken: tokenController.text,
                          apiKey: apiKeyController.text,
                          customHeaders: parseHeaderLines(headersController.text),
                          verifySsl: verifySsl,
                          pagingMode: pagingMode,
                          skipDetailView: skipDetailView,
                          labelFocus: labelFocus,
                          layout: layout,
                          feedKind: testedKind,
                        ),
                        existing: existingFeed,
                      );
                      // Its open pages follow (each holds a copy of it).
                      if (existingFeed != null) {
                        ref.read(feedSkipDetailProvider(existingFeed.id).notifier).state = skipDetailView;
                        ref.read(feedLabelFocusProvider(existingFeed.id).notifier).state = labelFocus;
                        ref.read(feedLayoutProvider(existingFeed.id).notifier).state = layout;
                      }
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    }
                  },
                  label: isSaving
                      ? SizedBox(
                          width: s(14.0),
                          height: s(14.0),
                          child: CircularProgressIndicator(color: colors['text_on_accent'], strokeWidth: 2),
                        )
                      : Text(
                          existingFeed == null ? context.l10n.catalogsAdd : context.l10n.catalogSave,
                          style: TextStyle(fontSize: s(14.0), fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
            // Esc: as Cancel. The route would take it only if a click
            // outside closed the dialog too (barrierDismissible), which
            // would lose what was typed.
            return Actions(
              actions: {
                DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) {
                  if (!isSaving) Navigator.pop(context);
                  return null;
                }),
              },
              child: dialog,
            );
          },
        );
      },
    );
  }

  /// Imports the Python app's catalogs, once asked; then offers its
  /// library folder, when it was another (and is still there).
  Future<void> _importPython(BuildContext context, WidgetRef ref, PythonImport import, Map<String, Color> colors) async {
    final l = context.l10n;
    final go = await confirmDialog(
      context,
      colors: colors,
      title: l.catalogsImportTitle,
      message: l.catalogsImportCount(import.feeds.length),
      confirmLabel: l.catalogsImportAction,
    );
    if (!go) return;
    await importPythonFeeds(ref.read(databaseProvider), ref.read(feedIconStoreProvider), import, const []);
    final folder = import.libraryDir;
    if (folder == null || p.equals(folder, ref.read(settingsProvider).libraryDir) || !Directory(folder).existsSync()) return;
    if (!context.mounted) return;
    final use = await confirmDialog(
      context,
      colors: colors,
      title: l.catalogsImportLibrary,
      message: folder,
      confirmLabel: l.commonYes,
      cancelLabel: l.commonNo,
    );
    if (use) await ref.read(settingsProvider.notifier).setLibraryDir(folder);
  }

  Future<void> _confirmDeleteFeed(
    BuildContext context,
    WidgetRef ref,
    Feed feed,
    Map<String, Color> colors,
  ) async {
    final yes = await confirmDialog(
      context,
      colors: colors,
      title: context.l10n.catalogDeleteTitle,
      message: context.l10n.catalogDeleteMessage(feed.name),
      confirmLabel: context.l10n.commonDelete,
      destructive: true,
    );
    if (yes) await ref.read(databaseProvider).deleteFeed(feed.id);
  }

  /// A group's title in the feed dialog.
  Widget _sectionTitle(String title, Map<String, Color> colors, double Function(double) s) => Padding(
        padding: EdgeInsets.only(bottom: s(4.0)),
        child: Text(title,
            style: TextStyle(fontSize: s(14.0), fontWeight: FontWeight.bold, color: colors['brand_primary'])),
      );

  InputDecoration _inputDecoration(String labelText, Map<String, Color> colors, double Function(double) s) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(color: colors['content_secondary'], fontSize: s(14.0)),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: colors['layout_divider']!, width: s(1.0)),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: colors['brand_primary']!, width: s(2.0)),
      ),
      errorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: colors['status_danger']!, width: s(1.0)),
      ),
      focusedErrorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: colors['status_danger']!, width: s(2.0)),
      ),
    );
  }
}
