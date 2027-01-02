import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../core/platform/app_mode.dart';
import '../core/platform/card_scale.dart';
import '../core/platform/ui_scale.dart';
import 'feed/python_import.dart';
import 'local/database.dart';
import 'local/app_data.dart';
import 'setup/page_certificate.dart';
import 'local/local_covers.dart';
import 'local/library_scanner.dart';
import 'api/download_manager.dart';
import 'library/app_storage.dart';
import 'library/library_store.dart';
import 'platform/ui_sounds.dart';

// Named constants for settings keys and defaults
const String kSettingLibraryDir = 'library_dir';
const String kSettingTheme = 'theme';
/// The card size as a scale of the base card (not Python's: it saves
/// small / medium / large under card_size, read once to carry it over).
const String kSettingCardScale = 'card_scale';
const String kSettingLegacyCardSize = 'card_size';
const String kSettingShowLabels = 'show_labels';

/// Catalogs: the breadcrumb row (the path bar) shown, where the layout has one.
const String kSettingShowPathBar = 'show_path_bar';

/// Settings > Debug: the reader shows its zoom level (Python: DEBUG set).
const String kSettingDebugZoomLevel = 'debug_show_zoom_level';
const String kSettingPageHttps = 'tv_page_https';

/// Settings > Debug: the debug bar on catalog pages (Python: shown with
/// DEBUG=1 or --debug).
const String kSettingDebugBar = 'debug_show_bar';

/// Settings > Advanced: a catalog group header's "Always Collapse in This
/// Catalog" menu item offered (groups already named keep collapsing).
const String kSettingAlwaysCollapseMenu = 'advanced_always_collapse_menu';

/// Settings > Misc.: catalogs' EPUB and MOBI downloads allowed (Python
/// allow_non_comic_downloads; off by default).
const String kSettingAllowNonComics = 'allow_non_comic_downloads';

/// Settings > Appearance: the launch animation (on by default, in every
/// mode).
const String kSettingStartupAnimation = 'startup_animation';

/// Settings > Appearance: the app's language, a language code;
/// [kLanguageAuto]: the device's.
const String kSettingLanguage = 'language';
const String kLanguageAuto = '';

/// Settings > Startup: where the app starts. [kStartLastVisited]: the
/// section last shown (not Settings: the library then), and the catalog
/// open when it was left; else the library, the catalog list, or one
/// catalog ([startFeedScreen]) at its start.
const String kSettingStartScreen = 'start_screen';
const String kStartLastVisited = '';
const String kStartLibrary = 'library';
const String kStartCatalogs = 'catalogs';
const String _kStartFeedPrefix = 'feed:';

/// The start screen that is catalog [id].
String startFeedScreen(String id) => '$_kStartFeedPrefix$id';

/// The catalog [screen] starts in, if it is one.
String? startFeedId(String screen) =>
    screen.startsWith(_kStartFeedPrefix) ? screen.substring(_kStartFeedPrefix.length) : null;
const String kSettingGroupBy = 'group_by';
const String kSettingLabelFocus = 'library_label_focus';
const String kSettingViewMode = 'view_mode';
const String kSettingShowMiscGroup = 'show_misc_group';

/// The library's Skip book details screen: a comic opens in the reader
/// (as a catalog's skip_detail_view).
const String kSettingLibrarySkipDetail = 'library_skip_detail';
/// The library's Layout: cards or lists (a catalog's, less Mixed:
/// kCatalogLayoutCards, kCatalogLayoutLists).
const String kSettingLibraryLayout = 'library_layout';
const List<String> kLibraryLayoutChoices = [kCatalogLayoutCards, kCatalogLayoutLists];
const String kSettingOpdsPagingMode = 'opds_paging_mode';
/// The tab last shown. A new key since the Downloads tab went (its indices
/// changed): the old 'last_nav_index' is ignored.
const String kSettingLastNavIndex = 'last_nav_tab';
const String kSettingLastFeedId = 'last_feed_id';

/// The library's sort (Python config library_sort_order and
/// library_sort_direction, with Python's values).
const String kSettingLibrarySortOrder = 'library_sort_order';
const String kSettingLibrarySortDirection = 'library_sort_direction';
const String kSortAlpha = 'alpha';
const String kSortPubDate = 'pub_date';
const String kSortAddedDate = 'added_date';
/// Not in Python: by when each comic was last opened (never read as oldest).
const String kSortLastRead = 'last_read';
const String kSortDescending = 'desc';
const String kSortAscending = 'asc';

/// Interface mode: kAppModeAuto or an AppMode value.
const String kSettingAppMode = 'app_mode';

/// The UI scale (Python ui_scale; core/platform/ui_scale.dart).
const String kSettingUiScale = 'ui_scale';

/// TV mode's interface sounds: a UiSoundLevel value (data/platform/ui_sounds.dart).
const String kSettingUiSounds = 'ui_sounds';


/// The reader's reading flow, for every book (Python config reader_flow):
/// kReaderFlowLtr, kReaderFlowRtl or kReaderFlowContinuous.
const String kSettingReaderFlow = 'reader_flow';
const String kReaderFlowLtr = 'ltr';
const String kReaderFlowRtl = 'rtl';
const String kReaderFlowContinuous = 'continuous';

/// Single, two-page or automatic (Python config reader_layout; values as
/// PageLayout.value).
const String kSettingReaderLayout = 'reader_layout';

/// In two-page layout the first page is a cover shown alone
/// (spread_offset_notes.md: reader_first_page_cover).
const String kSettingReaderFirstPageCover = 'reader_first_page_cover';

/// The reader's background (Python reader_bg_mode: BackgroundMode.value)
/// and its custom colour ("#rrggbb", Python reader_bg_color).
const String kSettingReaderBgMode = 'reader_bg_mode';
const String kSettingReaderBgColor = 'reader_bg_color';

/// Python Page Quality (reader_scaling_mode: PageQuality.value).
const String kSettingReaderScaling = 'reader_scaling_mode';

/// Touch mode's Tap / Swipe Page-Turn (TapTurn.value, SwipeTurn.value; not
/// in Python).
const String kSettingReaderTapTurn = 'reader_tap_turn';
const String kSettingReaderSwipeTurn = 'reader_swipe_turn';

/// Touch mode's Tap Zone Width: each side zone's share (kTouchTapZones).
const String kSettingReaderTapZone = 'reader_tap_zone';

/// Reset Zoom on Page Turn (bool; not in Python, which keeps the zoom).
const String kSettingReaderResetZoom = 'reader_reset_zoom_on_turn';

/// Show Page Number on Turn (bool; not in Python): unset, on in TV mode
/// only.
const String kSettingReaderPageNumber = 'reader_page_number_on_turn';

const String kDefaultTheme = 'teal';
const String kDefaultGroupBy = 'series';
const String kDefaultLabelFocus = 'series';
const String kDefaultViewMode = 'group'; // Grouped (Python: Folders): the grouping seen
const bool kDefaultShowMiscGroup = true;
const String kDefaultOpdsPagingMode = 'scrolled';

// Value constants to prevent magic strings / hard-coded literals
const String kViewModeFile = 'file';
const String kViewModeGrid = 'grid';
const String kViewModeGroup = 'group';

const String kOpdsPagingStandard = 'paged';
const String kOpdsPagingContinuous = 'scrolled';

const String kGroupBySeries = 'series';
const String kGroupByPublisher = 'publisher';
const String kGroupByWriter = 'writer';
const String kGroupByArtist = 'artist';

// The library's groups of comics lacking the field grouped by: keys,
// shown in the app's language (library_tab libraryGroupName).
const String kFallbackSeries = 'Standalone';
const String kFallbackPublisher = 'Unknown Publisher';
const String kFallbackWriter = 'Unknown Writer';
const String kFallbackArtist = 'Unknown Artist';

const String kThemeLight = 'light';
const String kThemeDark = 'dark';
const String kThemeOled = 'oled';
const String kThemeBlue = 'blue';
const String kThemeLightBlue = 'light_blue';
const String kThemeTeal = 'teal';

// Provider for SharedPreferences, overridden in main.dart
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError();
});

class SettingsState {
  final String libraryDir;
  final String theme;
  /// The card size: a scale of the base card (kCardScaleRange).
  final double cardScale;
  final bool showLabels;
  /// The path bar; null until switched, when it follows the mode
  /// (pathBarShown).
  final bool? showPathBar;
  final String groupBy;
  final String labelFocus;
  final String deviceId;
  final String viewMode;
  final bool showMiscGroup;
  final bool librarySkipDetail;
  final String libraryLayout;
  final String opdsPagingMode;
  final int lastNavIndex;
  final String lastFeedId;

  /// kAppModeAuto or an AppMode value; appModeProvider resolves it.
  final String appMode;

  /// The UI scale (Ctrl + / - / 0, Settings).
  final double uiScale;

  /// kSortAlpha, kSortPubDate, kSortAddedDate or kSortLastRead; and its direction.
  final String librarySortOrder;
  final bool librarySortAscending;

  /// Settings > Debug: the reader's zoom level badge.
  final bool debugZoomLevel;

  /// TV mode: the pages served to another device over HTTPS.
  final bool pageHttps;

  final bool debugBar;
  final bool alwaysCollapseMenu;
  final bool allowNonComics;
  final bool startupAnimation;
  final String language;

  /// Where the app starts ([kSettingStartScreen]).
  final String startScreen;

  /// TV mode's interface sounds.
  final UiSoundLevel uiSounds;

  SettingsState({
    required this.libraryDir,
    required this.theme,
    required this.cardScale,
    required this.showLabels,
    this.showPathBar,
    required this.groupBy,
    required this.labelFocus,
    required this.deviceId,
    required this.viewMode,
    required this.showMiscGroup,
    this.librarySkipDetail = false,
    this.libraryLayout = kCatalogLayoutCards,
    required this.opdsPagingMode,
    required this.lastNavIndex,
    required this.lastFeedId,
    this.appMode = kAppModeAuto,
    this.uiScale = kUiScaleDefault,
    this.librarySortOrder = kSortAlpha,
    this.librarySortAscending = true,
    this.debugZoomLevel = false,
    this.pageHttps = false,
    this.debugBar = false,
    this.alwaysCollapseMenu = false,
    this.allowNonComics = false,
    this.startupAnimation = true,
    this.language = kLanguageAuto,
    this.startScreen = kStartLastVisited,
    this.uiSounds = kDefaultUiSoundLevel,
  });

  SettingsState copyWith({
    String? libraryDir,
    String? theme,
    double? cardScale,
    bool? showLabels,
    bool? showPathBar,
    String? groupBy,
    String? labelFocus,
    String? deviceId,
    String? viewMode,
    bool? showMiscGroup,
    bool? librarySkipDetail,
    String? libraryLayout,
    String? opdsPagingMode,
    int? lastNavIndex,
    String? lastFeedId,
    String? appMode,
    double? uiScale,
    String? librarySortOrder,
    bool? librarySortAscending,
    bool? debugZoomLevel,
    bool? pageHttps,
    bool? debugBar,
    bool? alwaysCollapseMenu,
    bool? allowNonComics,
    bool? startupAnimation,
    String? language,
    String? startScreen,
    UiSoundLevel? uiSounds,
  }) {
    return SettingsState(
      libraryDir: libraryDir ?? this.libraryDir,
      theme: theme ?? this.theme,
      cardScale: cardScale ?? this.cardScale,
      showLabels: showLabels ?? this.showLabels,
      showPathBar: showPathBar ?? this.showPathBar,
      groupBy: groupBy ?? this.groupBy,
      labelFocus: labelFocus ?? this.labelFocus,
      deviceId: deviceId ?? this.deviceId,
      viewMode: viewMode ?? this.viewMode,
      showMiscGroup: showMiscGroup ?? this.showMiscGroup,
      librarySkipDetail: librarySkipDetail ?? this.librarySkipDetail,
      libraryLayout: libraryLayout ?? this.libraryLayout,
      opdsPagingMode: opdsPagingMode ?? this.opdsPagingMode,
      lastNavIndex: lastNavIndex ?? this.lastNavIndex,
      lastFeedId: lastFeedId ?? this.lastFeedId,
      appMode: appMode ?? this.appMode,
      uiScale: uiScale ?? this.uiScale,
      librarySortOrder: librarySortOrder ?? this.librarySortOrder,
      librarySortAscending: librarySortAscending ?? this.librarySortAscending,
      debugZoomLevel: debugZoomLevel ?? this.debugZoomLevel,
      pageHttps: pageHttps ?? this.pageHttps,
      debugBar: debugBar ?? this.debugBar,
      alwaysCollapseMenu: alwaysCollapseMenu ?? this.alwaysCollapseMenu,
      allowNonComics: allowNonComics ?? this.allowNonComics,
      startupAnimation: startupAnimation ?? this.startupAnimation,
      language: language ?? this.language,
      startScreen: startScreen ?? this.startScreen,
      uiSounds: uiSounds ?? this.uiSounds,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  final SharedPreferences _prefs;

  SettingsNotifier(this._prefs)
      : super(SettingsState(
          libraryDir: _prefs.getString(kSettingLibraryDir) ?? '',
          theme: _prefs.getString(kSettingTheme) ?? kDefaultTheme,
          cardScale: cardScaleFrom(_prefs.getDouble(kSettingCardScale), _prefs.getString(kSettingLegacyCardSize)),
          showLabels: _prefs.getBool(kSettingShowLabels) ?? true,
          showPathBar: _prefs.getBool(kSettingShowPathBar),
          groupBy: _prefs.getString(kSettingGroupBy) ?? kDefaultGroupBy,
          labelFocus: _prefs.getString(kSettingLabelFocus) ?? kDefaultLabelFocus,
          deviceId: _prefs.getString('device_id') ?? '',
          viewMode: _prefs.getString(kSettingViewMode) ?? kDefaultViewMode,
          showMiscGroup: _prefs.getBool(kSettingShowMiscGroup) ?? kDefaultShowMiscGroup,
          librarySkipDetail: _prefs.getBool(kSettingLibrarySkipDetail) ?? false,
          libraryLayout: switch (_prefs.getString(kSettingLibraryLayout)) {
            final l? when kLibraryLayoutChoices.contains(l) => l,
            _ => kCatalogLayoutCards,
          },
          opdsPagingMode: _prefs.getString(kSettingOpdsPagingMode) ?? kDefaultOpdsPagingMode,
          lastNavIndex: _prefs.getInt(kSettingLastNavIndex) ?? -1, // none: the shell's default
          lastFeedId: _prefs.getString(kSettingLastFeedId) ?? '',
          appMode: _prefs.getString(kSettingAppMode) ?? kAppModeAuto,
          uiScale: clampUiScale(_prefs.getDouble(kSettingUiScale)),
          librarySortOrder: _prefs.getString(kSettingLibrarySortOrder) ?? kSortAlpha,
          librarySortAscending: _prefs.getString(kSettingLibrarySortDirection) != kSortDescending,
          debugZoomLevel: _prefs.getBool(kSettingDebugZoomLevel) ?? false,
          pageHttps: _prefs.getBool(kSettingPageHttps) ?? false,
          debugBar: _prefs.getBool(kSettingDebugBar) ?? false,
          alwaysCollapseMenu: _prefs.getBool(kSettingAlwaysCollapseMenu) ?? false,
          allowNonComics: _prefs.getBool(kSettingAllowNonComics) ?? false,
          startupAnimation: _prefs.getBool(kSettingStartupAnimation) ?? true,
          language: _prefs.getString(kSettingLanguage) ?? kLanguageAuto,
          startScreen: _prefs.getString(kSettingStartScreen) ?? kStartLastVisited,
          uiSounds: UiSoundLevel.parse(_prefs.getString(kSettingUiSounds)),
        )) {
    if (state.libraryDir.isEmpty || appStorageMoves) {
      _initDefaultLibraryDir();
    }
    if (state.deviceId.isEmpty) {
      _initDeviceId();
    }
  }

  void _initDeviceId() {
    final newId = _generateUUIDv4();
    state = state.copyWith(deviceId: newId);
    _prefs.setString('device_id', newId);
  }

  String _generateUUIDv4() {
    final random = Random.secure();
    const hexDigits = '0123456789abcdef';
    final charCodes = List<int>.generate(36, (index) {
      if (index == 8 || index == 13 || index == 18 || index == 23) {
        return 45; // '-'
      }
      if (index == 14) {
        return 52; // '4'
      }
      final r = random.nextInt(16);
      final value = (index == 19) ? (r & 0x3) | 0x8 : r;
      return hexDigits.codeUnitAt(value);
    });
    return String.fromCharCodes(charCodes);
  }

  Future<void> _initDefaultLibraryDir() async {
    String defaultDir;
    if (Platform.isAndroid || Platform.isIOS) {
      final appDir = await getApplicationDocumentsDirectory();
      defaultDir = appStorageLibraryDir(appDir.path);
    } else {
      final homeDir = Platform.isWindows 
          ? Platform.environment['USERPROFILE'] 
          : Platform.environment['HOME'];
      defaultDir = p.join(homeDir ?? '', 'ComicCatcher');
    }
    state = state.copyWith(libraryDir: defaultDir);
    await _prefs.setString(kSettingLibraryDir, defaultDir);
  }

  Future<void> setLibraryDir(String dir) async {
    state = state.copyWith(libraryDir: dir);
    await _prefs.setString(kSettingLibraryDir, dir);
  }

  Future<void> setTheme(String themeName) async {
    state = state.copyWith(theme: themeName);
    await _prefs.setString(kSettingTheme, themeName);
  }

  Future<void> setCardScale(double scale) async {
    final value = kCardScaleRange.clamp(scale);
    state = state.copyWith(cardScale: value);
    await _prefs.setDouble(kSettingCardScale, value);
  }

  Future<void> setShowLabels(bool show) async {
    state = state.copyWith(showLabels: show);
    await _prefs.setBool(kSettingShowLabels, show);
  }

  Future<void> setShowPathBar(bool show) async {
    state = state.copyWith(showPathBar: show);
    await _prefs.setBool(kSettingShowPathBar, show);
  }

  Future<void> setDebugZoomLevel(bool show) async {
    state = state.copyWith(debugZoomLevel: show);
    await _prefs.setBool(kSettingDebugZoomLevel, show);
  }

  Future<void> setPageHttps(bool on) async {
    state = state.copyWith(pageHttps: on);
    await _prefs.setBool(kSettingPageHttps, on);
  }

  Future<void> setDebugBar(bool show) async {
    state = state.copyWith(debugBar: show);
    await _prefs.setBool(kSettingDebugBar, show);
  }

  Future<void> setAlwaysCollapseMenu(bool show) async {
    state = state.copyWith(alwaysCollapseMenu: show);
    await _prefs.setBool(kSettingAlwaysCollapseMenu, show);
  }

  Future<void> setAllowNonComics(bool allow) async {
    state = state.copyWith(allowNonComics: allow);
    await _prefs.setBool(kSettingAllowNonComics, allow);
  }

  Future<void> setStartupAnimation(bool show) async {
    state = state.copyWith(startupAnimation: show);
    await _prefs.setBool(kSettingStartupAnimation, show);
  }

  Future<void> setStartScreen(String screen) async {
    state = state.copyWith(startScreen: screen);
    await _prefs.setString(kSettingStartScreen, screen);
  }

  Future<void> setLanguage(String language) async {
    state = state.copyWith(language: language);
    await _prefs.setString(kSettingLanguage, language);
  }

  Future<void> setUiSounds(UiSoundLevel level) async {
    state = state.copyWith(uiSounds: level);
    await _prefs.setString(kSettingUiSounds, level.value);
  }

  Future<void> setLibrarySortOrder(String order) async {
    state = state.copyWith(librarySortOrder: order);
    await _prefs.setString(kSettingLibrarySortOrder, order);
  }

  Future<void> setLibrarySortAscending(bool ascending) async {
    state = state.copyWith(librarySortAscending: ascending);
    await _prefs.setString(kSettingLibrarySortDirection, ascending ? kSortAscending : kSortDescending);
  }

  Future<void> setGroupBy(String groupByVal) async {
    state = state.copyWith(groupBy: groupByVal);
    await _prefs.setString(kSettingGroupBy, groupByVal);
  }

  Future<void> setLabelFocus(String focus) async {
    state = state.copyWith(labelFocus: focus);
    await _prefs.setString(kSettingLabelFocus, focus);
  }

  Future<void> setViewMode(String mode) async {
    state = state.copyWith(viewMode: mode);
    await _prefs.setString(kSettingViewMode, mode);
  }

  Future<void> setShowMiscGroup(bool show) async {
    state = state.copyWith(showMiscGroup: show);
    await _prefs.setBool(kSettingShowMiscGroup, show);
  }

  Future<void> setLibrarySkipDetail(bool skip) async {
    state = state.copyWith(librarySkipDetail: skip);
    await _prefs.setBool(kSettingLibrarySkipDetail, skip);
  }

  Future<void> setLibraryLayout(String layout) async {
    state = state.copyWith(libraryLayout: layout);
    await _prefs.setString(kSettingLibraryLayout, layout);
  }

  Future<void> setOpdsPagingMode(String mode) async {
    state = state.copyWith(opdsPagingMode: mode);
    await _prefs.setString(kSettingOpdsPagingMode, mode);
  }

  Future<void> setLastNavIndex(int index) async {
    state = state.copyWith(lastNavIndex: index);
    await _prefs.setInt(kSettingLastNavIndex, index);
  }

  Future<void> setLastFeedId(String feedId) async {
    state = state.copyWith(lastFeedId: feedId);
    await _prefs.setString(kSettingLastFeedId, feedId);
  }

  /// [mode] null is automatic.
  Future<void> setAppMode(AppMode? mode) async {
    final value = mode?.value ?? kAppModeAuto;
    state = state.copyWith(appMode: value);
    await _prefs.setString(kSettingAppMode, value);
  }

  /// Python _change_scale / _reset_scale: saved at once.
  Future<void> setUiScale(double scale) async {
    final value = clampUiScale(scale);
    state = state.copyWith(uiScale: value);
    await _prefs.setDouble(kSettingUiScale, value);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsNotifier(prefs);
});

/// The operating system, by Platform.operatingSystem name ('web' in a
/// browser). Tests override it to stand in for another platform.
final hostOperatingSystemProvider = Provider<String>((ref) => kIsWeb ? 'web' : Platform.operatingSystem);

/// The mode asked for on the command line (--mode=), for this launch only.
final launchAppModeProvider = Provider<AppMode?>((ref) => null);

/// Plays the interface click at a volume (data/platform/ui_sounds.dart);
/// tests stand in for it.
final uiClickProvider = Provider<Future<void> Function(double volume)>((ref) => playUiClick);

/// The device is a TV (Android TV and its kin; data/platform/television.dart).
final televisionProvider = Provider<bool>((ref) => false);

/// The interface mode in effect (core/platform/app_mode.dart).
final appModeProvider = Provider<AppMode>(
  (ref) => resolveAppMode(
    ref.watch(settingsProvider.select((s) => s.appMode)),
    ref.watch(hostOperatingSystemProvider),
    launch: ref.watch(launchAppModeProvider),
    television: ref.watch(televisionProvider),
  ),
);

// Relational database provider
final databaseProvider = Provider<AppDatabase>((ref) {
  return AppDatabase();
});

// Download manager provider, reactive to changes in libraryDir without recreating the manager
final downloadManagerProvider = Provider<DownloadManager>((ref) {
  final initialDir = ref.read(settingsProvider).libraryDir;
  final manager = DownloadManager(downloadDirectory: initialDir.isNotEmpty ? initialDir : null);
  
  // Mid-scan, the scan runs again after.
  manager.onDownloadCompleted = (filePath) => ref.read(scanStateProvider.notifier).scan();
  // Python _update_download_badge: once the scan has the finished
  // downloads' rows, each is linked to the URL it came from (again each
  // time: a row made by a later scan is linked then).
  ref.listen<bool>(scanStateProvider.select((s) => s.isScanning), (was, scanning) {
    if (was == true && !scanning) recordDownloadSources(ref.read(databaseProvider), manager.tasks.values);
  });

  ref.listen<String>(
    settingsProvider.select((s) => s.libraryDir),
    (previous, next) {
      if (next.isNotEmpty) {
        manager.setDownloadDir(next);
      }
    },
    fireImmediately: true,
  );
  return manager;
});

/// The app's private library folder (phones), or null where the app's
/// folder is an ordinary one (or not yet known).
final appStorageLibraryDirProvider = Provider<String?>((ref) {
  if (!appStorageIsPrivate) return null;
  final docs = ref.watch(appDocumentsDirProvider).value;
  return docs == null ? null : appStorageLibraryDir(docs);
});

/// TV mode: this install's certificate for the pages served over HTTPS
/// (made the first time it is asked for).
final pageCertificateProvider = FutureProvider<PageCertificate>((ref) async => pageCertificate(await appDataDir()));

/// Where the library's comics are (the library setting).
final libraryStoreProvider = Provider<LibraryStore>((ref) => libraryStoreFor(
    ref.watch(settingsProvider.select((s) => s.libraryDir)),
    appStorageDir: ref.watch(appStorageLibraryDirProvider)));

/// A library comic's size in bytes (null when it can't be told).
final comicSizeProvider = FutureProvider.autoDispose.family<int?, String>(
    (ref, id) => ref.watch(libraryStoreProvider).sizeOf(id));

/// The library's folders (relative paths), as the last scan found them:
/// the Folders view's folders.
final libraryFoldersProvider = StateProvider<List<String>>((ref) => const []);

// Library scanner provider
final libraryScannerProvider = Provider<LibraryScanner>((ref) {
  final db = ref.watch(databaseProvider);
  final initialDir = ref.read(settingsProvider).libraryDir;
  final scanner = LibraryScanner(db: db, libraryDir: initialDir);
  ref.listen<String>(
    settingsProvider.select((s) => s.libraryDir),
    (previous, next) {
      if (next.isNotEmpty) {
        scanner.libraryDir = next;
      }
    },
    fireImmediately: true,
  );
  return scanner;
});

// Stream provider for all feeds in database
final feedsStreamProvider = StreamProvider<List<Feed>>((ref) {
  return ref.watch(databaseProvider).watchAllFeeds();
});

/// The Python app's catalogs and library folder, to import (desktops;
/// null when it left none).
final pythonImportProvider = FutureProvider<PythonImport?>((ref) => findPythonImport());

/// Catalog [id]'s Skip Book Details as changed while the app runs (View
/// Options or its edit dialog, which also save it); null until then. A
/// catalog's pages each hold a copy of the catalog, which a change
/// wouldn't reach.
final feedSkipDetailProvider = StateProvider.family<bool?, String>((ref, id) => null);

/// Catalog [id]'s label focus as changed while the app runs (View
/// Options, which also saves it); null until then (as
/// [feedSkipDetailProvider]).
final feedLabelFocusProvider = StateProvider.family<String?, String>((ref, id) => null);

/// Catalog [feed]'s label focus now: as changed while the app runs, else
/// its saved one ([feed] may be a page's copy of the catalog).
String labelFocusOf(WidgetRef ref, Feed feed) => ref.read(feedLabelFocusProvider(feed.id)) ?? feed.labelFocus;

/// Sets catalog [feed]'s Label Focus: live, and saved.
void setLabelFocusOf(WidgetRef ref, Feed feed, String focus) {
  ref.read(feedLabelFocusProvider(feed.id).notifier).state = focus;
  ref.read(databaseProvider).setFeedLabelFocus(feed.id, focus);
}

/// Whether catalog [feed]'s books lead with their series and number (its
/// Label Focus is Series; see [labelFocusOf]).
bool seriesFirstIn(WidgetRef ref, Feed feed) => labelFocusOf(ref, feed) == kLabelFocusSeries;

/// Catalog [id]'s layout as changed while the app runs (View Options,
/// which also saves it); null until then (as [feedLabelFocusProvider]).
final feedLayoutProvider = StateProvider.family<String?, String>((ref, id) => null);

/// Catalog [feed]'s layout now ([labelFocusOf]).
String layoutOf(WidgetRef ref, Feed feed) => ref.read(feedLayoutProvider(feed.id)) ?? feed.layout;

// Stream provider for all comics in database
final comicsStreamProvider = StreamProvider<List<Comic>>((ref) {
  return ref.watch(databaseProvider).watchAllComics();
});

// StateNotifierProvider to reactively expose DownloadManager tasks
class DownloadTasksNotifier extends StateNotifier<Map<String, DownloadTask>> {
  final DownloadManager _manager;

  DownloadTasksNotifier(this._manager) : super(Map.from(_manager.tasks)) {
    _manager.addListener(_onTasksChanged);
  }

  void _onTasksChanged() {
    if (mounted) {
      state = Map.from(_manager.tasks);
    }
  }

  @override
  void dispose() {
    _manager.removeListener(_onTasksChanged);
    super.dispose();
  }
}

final downloadTasksProvider = StateNotifierProvider<DownloadTasksNotifier, Map<String, DownloadTask>>((ref) {
  final manager = ref.watch(downloadManagerProvider);
  return DownloadTasksNotifier(manager);
});

// Future provider for app documents directory path
final appDocumentsDirProvider = FutureProvider<String>((ref) async {
  final dir = await getApplicationDocumentsDirectory();
  return dir.path;
});

/// The app was started with --debug=... (main overrides this): the debug
/// bar shows whatever the setting says (Python: DEBUG=1 or --debug).
final launchedWithDebugProvider = Provider<bool>((ref) => false);

/// The debug bar on catalog pages: Settings > Debug, or --debug.
final debugBarShownProvider = Provider<bool>((ref) =>
    ref.watch(launchedWithDebugProvider) || ref.watch(settingsProvider.select((s) => s.debugBar)));

/// The app's own folder (appDataDir): the database and local covers.
final appDataDirProvider = FutureProvider<String>((ref) => appDataDir());

// ScanState holds scanning progress information
class ScanState {
  final bool isScanning;
  final int current;
  final int total;
  final ScanPhase phase;

  ScanState({
    this.isScanning = false,
    this.current = 0,
    this.total = 0,
    this.phase = ScanPhase.done,
  });
}

class ScanNotifier extends StateNotifier<ScanState> {
  final LibraryScanner _scanner;

  /// Asked for while a scan ran: scan again once it ends (a folder change
  /// or a finished download mid-scan isn't lost).
  bool _again = false;

  ScanNotifier(this._scanner) : super(ScanState());

  Future<void> scan() async {
    if (state.isScanning) {
      _again = true;
      return;
    }
    state = ScanState(isScanning: true, phase: ScanPhase.starting);

    _scanner.onProgress = (current, total, phase) {
      if (mounted) {
        state = ScanState(
          isScanning: true,
          current: current,
          total: total,
          phase: phase,
        );
      }
    };

    _scanner.onFinished = (changed) {
      if (mounted) {
        state = ScanState(isScanning: false);
      }
    };

    _scanner.onMoved = (from, to) async {
      try {
        final dataDir = await appDataDir();
        final cover = File(localCoverPath(dataDir, from));
        if (await cover.exists()) await cover.rename(localCoverPath(dataDir, to));
      } catch (_) {}
    };

    _scanner.onCover = (filePath, coverBytes) async {
      try {
        final coverFile = File(localCoverPath(await appDataDir(), filePath));
        await coverFile.parent.create(recursive: true);
        await coverFile.writeAsBytes(coverBytes);
      } catch (_) {}
    };

    await _scanner.scan();
    if (_again && mounted) {
      _again = false;
      await scan();
    }
  }
}

final scanStateProvider = StateNotifierProvider<ScanNotifier, ScanState>((ref) {
  final scanner = ref.watch(libraryScannerProvider);
  final notifier = ScanNotifier(scanner);
  scanner.onFolders = (folders) => ref.read(libraryFoldersProvider.notifier).state = folders;
  // Python _on_library_path_changed -> set_dirty -> refresh_and_scan: a new
  // folder is scanned (its comics in, the old folder's out).
  ref.listen<String>(settingsProvider.select((s) => s.libraryDir), (previous, next) {
    if (next.isEmpty || next == previous) return;
    scanner.libraryDir = next;
    notifier.scan();
  });
  return notifier;
});
