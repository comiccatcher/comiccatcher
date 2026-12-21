// The one reader screen, for local comics and streamed OPDS books alike
// (see ReaderBook): the viewport, the overlays (reader_chrome.dart), the
// menu, help, full screen and progress.
//
// Overlays follow Python: shown when the reader opens, hidden after
// OVERLAY_HIDE_MS when "Auto-Hide Controls" is on (not while scrubbing);
// the middle tap / click and Enter toggle them. On desktop the mouse
// cursor hides after CURSOR_HIDE_MS without movement. On phones the
// system bars come and go with the overlays.
//
// port: ui/base_reader.py (_bump_activity, _show_overlays, _hide_overlays,
//       _bump_cursor, _toggle_help, _toggle_auto_hide, _toggle_fullscreen,
//       _update_settings_menu, slider handlers, _setup_reader, _show_page
//       counter)

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../window_title.dart';
import '../../core/reader/fit_zoom.dart';
import '../../core/reader/reader_behavior.dart';
import '../../data/providers.dart';
import '../../data/reader/page_source.dart';
import '../../data/reader/reader_book.dart';
import '../components/app_icon.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import 'page_scrubber.dart';
import 'reader_chrome.dart';
import 'reader_viewport.dart';

/// Progress is written this long after the page last changed.
const Duration kProgressSaveDelay = Duration(seconds: 1);

/// Python OVERLAY_HIDE_MS and CURSOR_HIDE_MS.
const Duration kOverlayHide = Duration(milliseconds: 8000);
const Duration kCursorHide = Duration(milliseconds: 5000);

class ReaderScreen extends ConsumerStatefulWidget {
  final ReaderBook book;
  final bool rtl;
  const ReaderScreen({super.key, required this.book, this.rtl = false});

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  PageSource? _source;
  Object? _error;
  int _index = 0;
  Timer? _saveTimer;

  final _viewportKey = GlobalKey<ReaderViewportState>();
  final _stackKey = GlobalKey();
  final _menuButtonKey = GlobalKey();
  final MenuController _menu = MenuController();
  late final SharedPreferences _prefs;

  // Overlays (Python _overlays_visible, _auto_hide_controls, _overlay_timer).
  bool _overlays = true;
  bool _autoHide = true;
  Timer? _overlayTimer;

  // Scrubber: the page under a drag, whether dragging, and the preview.
  int? _scrubPage;
  bool _scrubDragging = false;
  ({int page, Offset anchor})? _preview;

  bool _help = false;
  bool _fullScreen = false;

  // Cursor (desktop).
  bool _cursorHidden = false;
  Timer? _cursorTimer;

  late final WindowTitle _windowTitle;

  bool get _mobile => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  bool get _desktop => !kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS);
  ReaderChromeMetrics get _metrics => _mobile ? ReaderChromeMetrics.touch : ReaderChromeMetrics.desktop;
  ReaderViewportState? get _viewport => _viewportKey.currentState;

  @override
  void initState() {
    super.initState();
    _prefs = ref.read(sharedPreferencesProvider);
    // Desktop window title: "ComicCatcher - <book>" while reading.
    _windowTitle = ref.read(windowTitleProvider)..setBook(widget.book.title);
    _autoHide = _prefs.getBool(kSettingReaderAutoHide) ?? true;
    _applySystemUi();
    _bumpActivity();
    _bumpCursor();
    if (_desktop) {
      windowManager.isFullScreen().then((v) {
        if (mounted) setState(() => _fullScreen = v);
      }, onError: (_) {});
    }
    _open();
  }

  Future<void> _open() async {
    try {
      final opened = await widget.book.open();
      if (!mounted) {
        await opened.source.close();
        return;
      }
      setState(() {
        _source = opened.source;
        _index = opened.startIndex;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _overlayTimer?.cancel();
    _cursorTimer?.cancel();
    _saveProgress();
    _source?.close();
    widget.book.close();
    _windowTitle.setBook(null);
    if (_mobile) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ---- Overlays ----------------------------------------------------------------

  void _applySystemUi() {
    if (!_mobile) return;
    SystemChrome.setEnabledSystemUIMode(_overlays ? SystemUiMode.edgeToEdge : SystemUiMode.immersiveSticky);
  }

  void _setOverlays(bool visible) {
    if (_overlays == visible) return;
    setState(() {
      _overlays = visible;
      if (!visible) _preview = null;
    });
    _applySystemUi();
  }

  /// Python _bump_activity: shows the overlays (unless [ensureOverlays] is
  /// false) and restarts the auto-hide timer.
  void _bumpActivity({bool ensureOverlays = true}) {
    if (ensureOverlays && !_overlays) _setOverlays(true);
    _overlayTimer?.cancel();
    if (_autoHide) _overlayTimer = Timer(kOverlayHide, _hideOverlays);
  }

  /// Python _hide_overlays: not while the scrubber is being dragged.
  void _hideOverlays() {
    if (_scrubDragging) {
      if (_autoHide) _overlayTimer = Timer(kOverlayHide, _hideOverlays);
      return;
    }
    _setOverlays(false);
  }

  /// Middle tap / click and Enter.
  void _toggleOverlays() {
    if (_overlays) {
      _hideOverlays();
      _overlayTimer?.cancel();
    } else {
      _bumpActivity();
    }
  }

  void _toggleAutoHide() {
    setState(() => _autoHide = !_autoHide);
    _prefs.setBool(kSettingReaderAutoHide, _autoHide);
    _bumpActivity();
  }

  // ---- Cursor (desktop) -----------------------------------------------------------

  void _bumpCursor() {
    if (!_desktop) return;
    if (_cursorHidden) setState(() => _cursorHidden = false);
    _cursorTimer?.cancel();
    _cursorTimer = Timer(kCursorHide, () {
      if (mounted) setState(() => _cursorHidden = true);
    });
  }

  // ---- Help, menu, full screen ------------------------------------------------------

  void _toggleHelp() {
    _bumpActivity();
    setState(() => _help = !_help);
    if (!_help) _viewport?.requestFocus();
  }

  void _closeHelp() {
    setState(() => _help = false);
    _viewport?.requestFocus();
  }

  /// Opens the menu under its button, or (M key) in the middle of the reader.
  void _openMenu({bool centred = false}) {
    final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stack == null) return;
    final button = _menuButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final at = !centred && button != null
        ? stack.globalToLocal(button.localToGlobal(Offset(0, button.size.height)))
        : stack.size.center(Offset.zero);
    setState(() {}); // menu entries reflect the current fit and settings
    _menu.open(position: at);
  }

  Future<void> _toggleFullScreen() async {
    if (!_desktop) return;
    final next = !await windowManager.isFullScreen();
    await windowManager.setFullScreen(next);
    if (mounted) setState(() => _fullScreen = next);
  }

  void _onScreenAction(ReaderAction a) {
    switch (a) {
      case ReaderAction.showHelp:
        _toggleHelp();
      case ReaderAction.showMenu:
        _bumpActivity(ensureOverlays: false);
        _openMenu(centred: true);
      case ReaderAction.toggleFullScreen:
        _toggleFullScreen();
      default:
        break;
    }
  }

  void _exit() => Navigator.of(context).maybePop();

  // ---- Pages and progress -----------------------------------------------------------

  void _onIndexChanged(int i) {
    setState(() => _index = i);
    _saveTimer?.cancel();
    _saveTimer = Timer(kProgressSaveDelay, _saveProgress);
  }

  void _saveProgress() {
    final source = _source;
    if (source == null) return;
    widget.book.savePosition(_index, source.pageCount);
  }

  void _onBoundary(bool atEnd) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(atEnd ? 'Last page' : 'First page'),
      duration: const Duration(milliseconds: 900),
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ---- Build -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final colors = ref.watch(themeProvider).colors;
    return Scaffold(
      backgroundColor: colors['reader_page_bg'],
      body: switch ((source, _error)) {
        (_, final Object e) => _Message(
            color: colors['reader_overlay_text_dim']!,
            icon: Icons.error_outline,
            text: e.toString(),
            action: TextButton(onPressed: _exit, child: const Text('Back')),
          ),
        (null, _) => _Message(color: colors['reader_overlay_text_dim']!, icon: null, text: 'Opening…'),
        (final PageSource s, _) => _reader(s, colors),
      },
    );
  }

  Widget _reader(PageSource s, Map<String, Color> colors) {
    final shown = _scrubPage ?? _index;
    final reader = Stack(
      key: _stackKey,
      children: [
        Positioned.fill(
          child: ReaderViewport(
            key: _viewportKey,
            source: s,
            index: _index,
            rtl: widget.rtl,
            onIndexChanged: _onIndexChanged,
            onToggleChrome: _toggleOverlays,
            onBoundary: _onBoundary,
            onExit: _exit,
            onScreenAction: _onScreenAction,
            colors: colors,
          ),
        ),
        if (_overlays) ...[
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: ReaderHeader(
              metrics: _metrics,
              colors: colors,
              title: widget.book.title,
              subtitle: widget.book.subtitle,
              onBack: _exit,
              menuButton: ReaderBarButton(
                key: _menuButtonKey,
                metrics: _metrics,
                colors: colors,
                icon: 'menu',
                tooltip: 'Reader Settings',
                onPressed: () {
                  _bumpActivity();
                  _openMenu();
                },
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ReaderFooter(
              metrics: _metrics,
              colors: colors,
              counter: '${shown + 1} / ${s.pageCount}',
              scrubber: PageScrubber(
                pageCount: s.pageCount,
                index: shown,
                rtl: widget.rtl,
                activeColor: colors['brand_primary']!,
                colors: colors,
                onScrub: (i) {
                  if (i != _scrubPage) HapticFeedback.selectionClick();
                  setState(() => _scrubPage = i);
                },
                onJump: (i) {
                  setState(() => _scrubPage = null);
                  if (i != _index) _onIndexChanged(i);
                },
                onPreview: (r) {
                  final stack = _stackKey.currentContext?.findRenderObject() as RenderBox?;
                  setState(() => _preview = r == null || stack == null
                      ? null
                      : (page: r.page, anchor: stack.globalToLocal(r.anchor)));
                },
                onDragging: (d) {
                  _scrubDragging = d;
                  if (!d) _bumpActivity();
                },
              ),
            ),
          ),
          if (_preview != null)
            ScrubPreview(
              source: s,
              colors: colors,
              page: _preview!.page,
              anchor: _preview!.anchor,
              readerWidth: MediaQuery.sizeOf(context).width,
            ),
        ],
        if (_help)
          Positioned.fill(child: ReaderHelp(colors: colors, fullScreen: _desktop, onClose: _closeHelp)),
      ],
    );

    final menu = MenuAnchor(
      controller: _menu,
      onClose: () => _viewport?.requestFocus(),
      style: MenuStyle(backgroundColor: WidgetStatePropertyAll(colors['bg_header'])),
      menuChildren: _menuEntries(colors),
      child: reader,
    );

    if (!_desktop) return menu;
    return Listener(
      onPointerDown: (_) => _bumpCursor(),
      onPointerMove: (_) => _bumpCursor(),
      child: MouseRegion(
        onHover: (_) => _bumpCursor(),
        cursor: _cursorHidden ? SystemMouseCursors.none : MouseCursor.defer,
        child: menu,
      ),
    );
  }

  /// Python _update_settings_menu, with the entries whose features exist.
  List<Widget> _menuEntries(Map<String, Color> colors) {
    final fg = colors['content_primary']!;
    final size = UIConstants.s(18);
    Widget icon(String name) => AppIcon(name, size: size, color: fg);
    final text = TextStyle(color: fg);
    final fit = _viewport?.controller.fit ?? FitMode.fitPage;
    return [
      if (_desktop)
        MenuItemButton(
          leadingIcon: icon(_fullScreen ? 'minimize' : 'fullscreen'),
          onPressed: _toggleFullScreen,
          child: Text(_fullScreen ? 'Exit Full Screen (F11)' : 'Enter Full Screen (F11)', style: text),
        ),
      MenuItemButton(leadingIcon: icon('back'), onPressed: _exit, child: Text('Exit Reader (Esc)', style: text)),
      MenuItemButton(leadingIcon: icon('help'), onPressed: _toggleHelp, child: Text('Show Help (H)', style: text)),
      const Divider(height: 1),
      SubmenuButton(
        leadingIcon: icon(kFitIcons[fit]!),
        menuStyle: MenuStyle(backgroundColor: WidgetStatePropertyAll(colors['bg_header'])),
        menuChildren: [
          for (final mode in FitMode.cycle)
            MenuItemButton(
              leadingIcon: icon(kFitIcons[mode]!),
              trailingIcon: mode == fit ? Icon(Icons.check, size: size, color: fg) : SizedBox(width: size),
              onPressed: () => _viewport?.controller.setFit(mode),
              child: Text(kFitLabels[mode]!, style: text),
            ),
        ],
        child: Text('Page Scaling', style: text),
      ),
      const Divider(height: 1),
      CheckboxMenuButton(
        value: _autoHide,
        onChanged: (_) => _toggleAutoHide(),
        child: Text('Auto-Hide Controls', style: text),
      ),
    ];
  }
}

class _Message extends StatelessWidget {
  final Color color;
  final IconData? icon;
  final String text;
  final Widget? action;
  const _Message({required this.color, required this.icon, required this.text, this.action});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(UIConstants.s(24)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon == null)
                const CircularProgressIndicator()
              else
                Icon(icon, color: color, size: UIConstants.s(48)),
              SizedBox(height: UIConstants.s(16)),
              Text(text, textAlign: TextAlign.center, style: TextStyle(color: color)),
              if (action != null) ...[SizedBox(height: UIConstants.s(8)), action!],
            ],
          ),
        ),
      ),
    );
  }
}
