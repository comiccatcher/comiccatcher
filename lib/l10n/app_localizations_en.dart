// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navLibrary => 'Library';

  @override
  String get navCatalogs => 'Catalogs';

  @override
  String get navSettings => 'Settings';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonYes => 'Yes';

  @override
  String get commonNo => 'No';

  @override
  String get commonDetails => 'Details';

  @override
  String get commonSelect => 'Select';

  @override
  String get commonMarkRead => 'Mark Read';

  @override
  String get commonMarkUnread => 'Mark Unread';

  @override
  String get commonExpandAll => 'Expand All';

  @override
  String get commonCollapseAll => 'Collapse All';

  @override
  String get groupAlwaysCollapse => 'Always Collapse in This Catalog';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryHelpTitle => 'Library Controls';

  @override
  String get libraryHelpLayout => 'Cycle layout (Folders, Grouped, Grid)';

  @override
  String get libraryHelpBulk => 'Perform bulk action (Delete)';

  @override
  String get libraryHelpGrouping =>
      'Cycle grouping mode (Series, Publisher, Writer, Artist)';

  @override
  String get libraryHelpMarkRead => 'Mark selection as read';

  @override
  String get libraryHelpMarkUnread => 'Mark selection as unread';

  @override
  String get libraryHelpEscape => 'Leave selection, or go up a folder';

  @override
  String get libraryScan => 'Scan Library';

  @override
  String get libraryViewPreferences => 'View Options';

  @override
  String get libraryDeleteSelected => 'Delete Selected';

  @override
  String get libraryEmpty => 'Your library is empty';

  @override
  String get libraryEmptyHint =>
      'Tap the scan icon above to search your library folder.';

  @override
  String libraryEmptyTvHint(String icon) {
    return 'Download comics from your configured catalogs, or send files from a phone or computer using the $icon button above.';
  }

  @override
  String libraryFolder(String path) {
    return 'Folder: $path';
  }

  @override
  String get libraryFolderEmpty => 'This folder is empty';

  @override
  String get libraryMarkGroupRead => 'Mark Group as Read';

  @override
  String get libraryMarkGroupUnread => 'Mark Group as Unread';

  @override
  String get libraryDeleteGroup => 'Delete Group';

  @override
  String get libraryConfirmDeletion => 'Confirm Deletion';

  @override
  String libraryDeleteGroupMessage(String group) {
    return 'Delete all comics in \"$group\"? This will remove the files permanently.';
  }

  @override
  String libraryLoadError(String error) {
    return 'Error loading library: $error';
  }

  @override
  String get libraryScanning => 'Scanning Library...';

  @override
  String libraryScanProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get libraryDeleteComic => 'Delete Comic';

  @override
  String libraryDeleteComicMessage(String title) {
    return 'Are you sure you want to delete $title from disk and library?';
  }

  @override
  String get libraryThisComic => 'this comic';

  @override
  String get libraryShowLabels => 'Show Labels';

  @override
  String get libraryMiscGrouping => 'Misc Grouping';

  @override
  String get libraryFileMode => 'File';

  @override
  String get libraryGridMode => 'All Comics';

  @override
  String get libraryGroupMode => 'Grouped';

  @override
  String get libraryViewMode => 'View Mode';

  @override
  String get libraryCardSize => 'Card Size';

  @override
  String get librarySmallerCards => 'Smaller cards (Shift+Z)';

  @override
  String get libraryLargerCards => 'Larger cards (Z)';

  @override
  String get librarySeries => 'Series';

  @override
  String get libraryPublisher => 'Publisher';

  @override
  String get libraryWriter => 'Writer';

  @override
  String get libraryArtist => 'Artist';

  @override
  String get libraryGroupBy => 'Group By';

  @override
  String get libraryTitleLabel => 'Title';

  @override
  String get libraryLabelFocus => 'Label Focus';

  @override
  String get catalogLabelAsSent => 'Server\'s Title';

  @override
  String get librarySortAlpha => 'A-Z';

  @override
  String get libraryDateAdded => 'Date Added';

  @override
  String get libraryPublicationDate => 'Publication Date';

  @override
  String get libraryLastRead => 'Last Read';

  @override
  String get librarySortBy => 'Sort By';

  @override
  String get libraryAscending => 'Ascending';

  @override
  String get libraryDescending => 'Descending';

  @override
  String get librarySortDirection => 'Sort Direction';

  @override
  String get libraryBulkDelete => 'Confirm Bulk Delete';

  @override
  String libraryBulkDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Are you sure you want to permanently delete $count comics?',
      one: 'Are you sure you want to permanently delete 1 comic?',
    );
    return '$_temp0\nThis action cannot be undone and will delete the files from your disk.';
  }

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonEdit => 'Edit';

  @override
  String get keyArrows => 'Arrows';

  @override
  String get catalogsTitle => 'Catalogs';

  @override
  String get catalogsHelpTitle => 'Catalog Selection Controls';

  @override
  String get catalogsHelpSection => 'FEED LIST';

  @override
  String get catalogsHelpNavigate => 'Navigate catalogs';

  @override
  String get catalogsHelpOpen => 'Open focused catalog';

  @override
  String get catalogsHelpAdd => 'Add a new OPDS catalog';

  @override
  String get catalogsAdd => 'Add Catalog';

  @override
  String get catalogsEmpty => 'No catalogs added yet.';

  @override
  String get catalogsEmptyHint => 'Tap the + button to add a new OPDS catalog.';

  @override
  String catalogsEmptyTvHint(String icon) {
    return 'Add a catalog from a phone or computer using the $icon button above.';
  }

  @override
  String catalogsLoadError(String error) {
    return 'Error loading catalogs: $error';
  }

  @override
  String get catalogMenuTooltip => 'Catalog options';

  @override
  String get catalogAddTitle => 'Add New Catalog';

  @override
  String get catalogEditTitle => 'Edit Catalog';

  @override
  String get catalogConnection => 'Connection';

  @override
  String get catalogName => 'Name';

  @override
  String get catalogNameRequired => 'Please enter a name';

  @override
  String get catalogUrl => 'URL';

  @override
  String get catalogUrlRequired => 'Please enter a URL';

  @override
  String get catalogUrlInvalid => 'Please enter a valid URL';

  @override
  String get catalogAuthentication => 'Authentication';

  @override
  String get catalogAuthNone => 'None';

  @override
  String get catalogAuthBasic => 'Username / Password';

  @override
  String get catalogAuthBearer => 'Bearer Token';

  @override
  String get catalogAuthApiKey => 'API Key';

  @override
  String get catalogUsername => 'Username';

  @override
  String get catalogPassword => 'Password';

  @override
  String get catalogToken => 'Token';

  @override
  String get catalogVerifySsl => 'Verify SSL Certificates';

  @override
  String get catalogVerifySslHint =>
      'Uncheck if the server uses a self-signed or invalid certificate.';

  @override
  String get catalogCustomHeaders => 'Custom Headers';

  @override
  String get catalogCustomHeadersHint =>
      'Header-Name: Value (one per line)\ne.g. User-Agent: Foliate/3.3.0';

  @override
  String get catalogTesting => 'Testing...';

  @override
  String get catalogTestConnection => 'Test Connection';

  @override
  String get catalogBrowsing => 'Browsing';

  @override
  String get catalogPagingStyle => 'Paging Style';

  @override
  String get catalogPagingScrolled => 'Continuous / Scrolled';

  @override
  String get catalogPagingPaged => 'Paged Navigation';

  @override
  String get catalogSkipDetail => 'Skip book details screen';

  @override
  String get catalogSave => 'Save Catalog';

  @override
  String get catalogDeleteTitle => 'Delete Catalog';

  @override
  String catalogDeleteMessage(String name) {
    return 'Are you sure you want to delete the catalog \"$name\"?';
  }

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get browserHelpTitle => 'Browser Controls';

  @override
  String get browserHelpLayout => 'Cycle layout / paging mode';

  @override
  String get browserHelpBulk => 'Perform bulk action (Download)';

  @override
  String browserPosition(int item, int total, int page) {
    return 'Item $item of $total · Page $page';
  }

  @override
  String get browserFilterSort => 'Filter and Sort';

  @override
  String get browserViewOptions => 'View Options';

  @override
  String get browserLoadError => 'Failed to load catalog page';

  @override
  String get browserNoDownloads => 'No Downloads Available';

  @override
  String get browserNoDownloadsMessage =>
      'None of the selected items have acquisition links.';

  @override
  String get browserBulkDownload => 'Confirm Bulk Download';

  @override
  String browserBulkDownloadMessage(String items) {
    return 'Are you sure you want to download $items?';
  }

  @override
  String pagingLoadingOf(int page, int total) {
    return 'Page $page (of $total)';
  }

  @override
  String pagingLoading(int page) {
    return 'Loading Page $page…';
  }

  @override
  String pagingPageOf(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String pagingPage(int page) {
    return 'Page $page';
  }

  @override
  String get pagingFirst => 'First page';

  @override
  String get pagingPrevious => 'Previous page';

  @override
  String get pagingNext => 'Next page';

  @override
  String get pagingLast => 'Last page';

  @override
  String get feedBrowseTab => 'Browse';

  @override
  String get feedSearchTab => 'Search';

  @override
  String get feedCloseTabs => 'Close Search';

  @override
  String get feedControlsHelpSection => 'FEED CONTROLS';

  @override
  String get feedControlsHelpBrowse => 'Switch to Browse tab';

  @override
  String get feedControlsHelpSearch => 'Switch to Search tab';

  @override
  String get viewCardSize => 'Card size';

  @override
  String get viewDisplay => 'Display';

  @override
  String get viewScrolled => 'Scrolled';

  @override
  String get viewPaged => 'Paged';

  @override
  String get viewShowLabels => 'Show labels';

  @override
  String get viewShowPathBar => 'Show path bar';

  @override
  String get crumbHome => 'Home';

  @override
  String get crumbBackHome => 'Back to Catalog Home';

  @override
  String get crumbJumpStart => 'Jump back to Start';

  @override
  String get selectMode => 'Select Mode';

  @override
  String get searchPageTitle => 'Search Catalog';

  @override
  String get searchHint => 'Enter search query...';

  @override
  String get searchButton => 'Search';

  @override
  String get searchHistory => '🕒 History';

  @override
  String get searchFavorites => '⭐ Favorites';

  @override
  String get searchClearHistory => 'Clear History';

  @override
  String get searchUnsupported => 'Search is not supported by this catalog.';

  @override
  String get searchPin => 'Pin to favorites';

  @override
  String get commonRemove => 'Remove';

  @override
  String get searchHelpTitle => 'Search Dashboard';

  @override
  String get searchHelpSection => 'SEARCH DASHBOARD';

  @override
  String get searchHelpFocus => 'Focus search box';

  @override
  String get searchHelpSearch => 'Perform search with selected';

  @override
  String get searchHelpDown => 'Move from search box to list';

  @override
  String get searchHelpUp => 'Move from list back to search box';

  @override
  String get searchHelpSwitch => 'Switch between History and Favorites';

  @override
  String get searchHelpDelete => 'Delete selected item';

  @override
  String get searchHelpPin => 'Pin to favorites (History only)';

  @override
  String get keyDown => 'Down';

  @override
  String get keyUp => 'Up';

  @override
  String get keyLeftRight => 'Left / Right';

  @override
  String get detailUnknownBook => 'Unknown Book';

  @override
  String get detailReadLibraryCopy => 'Read Library Copy';

  @override
  String detailNote(String notes) {
    return 'Note: $notes';
  }

  @override
  String get detailStreamingUnavailable => 'Page streaming not available';

  @override
  String get detailHelpTitleLibrary => 'Library Details Controls';

  @override
  String get detailHelpTitleCatalog => 'Comic Details Controls';

  @override
  String get detailHelpSection => 'DETAIL CONTROLS';

  @override
  String get detailHelpRead => 'Read this comic';

  @override
  String get detailHelpDownload => 'Download this comic';

  @override
  String get detailHelpScroll => 'Scroll details';

  @override
  String get detailHelpPage => 'Scroll by a page, to the top or the end';

  @override
  String get detailHelpBack => 'Go back';

  @override
  String get keyPaging => 'Page Up / Page Down / Home / End';

  @override
  String detailFinished(int total) {
    return 'Finished: $total pages read';
  }

  @override
  String detailPageOfPercent(int current, int total, int percent) {
    return 'Page $current of $total ($percent%)';
  }

  @override
  String detailPageOf(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String detailPages(int total) {
    return '$total Pages';
  }

  @override
  String detailProgress(int percent) {
    return 'Progress: $percent%';
  }

  @override
  String get detailShowLess => 'Show Less';

  @override
  String get detailShowMore => 'Show More';

  @override
  String get detailReadNow => 'Read Now';

  @override
  String get detailReadAgain => 'Read Again';

  @override
  String get detailResume => 'Resume';

  @override
  String get detailDownload => 'Download';

  @override
  String get detailBookDetails => 'Book Details';

  @override
  String get detailRelated => 'Related';

  @override
  String get detailPending => 'Pending...';

  @override
  String get detailDownloading => 'Downloading...';

  @override
  String get detailDownloaded => 'Downloaded';

  @override
  String detailFailed(String error) {
    return 'Failed: $error';
  }

  @override
  String get detailUnknownError => 'Unknown error';

  @override
  String get detailRetryDownload => 'Retry Download';

  @override
  String get detailFilePath => 'File Path';

  @override
  String get detailGenre => 'Genre';

  @override
  String get detailSubjects => 'Subjects';

  @override
  String get detailLinks => 'Links';

  @override
  String labelColon(String label) {
    return '$label:';
  }

  @override
  String get roleWriter => 'Writer';

  @override
  String get roleAuthor => 'Author';

  @override
  String get roleArtist => 'Artist';

  @override
  String get rolePenciller => 'Penciller';

  @override
  String get roleInker => 'Inker';

  @override
  String get roleColorist => 'Colorist';

  @override
  String get roleLetterer => 'Letterer';

  @override
  String get roleCoverArtist => 'Cover Artist';

  @override
  String get roleEditor => 'Editor';

  @override
  String get roleContributor => 'Contributor';

  @override
  String get seeAll => 'More';

  @override
  String seeAllCount(int total) {
    return 'More ($total)';
  }

  @override
  String sizeBytes(String size) {
    return '$size B';
  }

  @override
  String sizeKB(String size) {
    return '$size KB';
  }

  @override
  String sizeMB(String size) {
    return '$size MB';
  }

  @override
  String sizeGB(String size) {
    return '$size GB';
  }

  @override
  String pageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String openInBrowser(String url) {
    return 'Open in browser: $url';
  }

  @override
  String get commonRead => 'Read';

  @override
  String get readerResetZoom => 'Reset Zoom on Page Turn';

  @override
  String get readerPageNumber => 'Show Page Number on Turn';

  @override
  String get readerTapTurn => 'Tap Page-Turn';

  @override
  String get readerSwipeTurn => 'Swipe Page-Turn';

  @override
  String get readerTapZone => 'Tap Zone Width';

  @override
  String get readerLastPage => 'Last page';

  @override
  String get readerFirstPage => 'First page';

  @override
  String get readerChooseBackground => 'Select Background Color';

  @override
  String get readerOffsetSwapped => 'Two-page offset swapped';

  @override
  String get readerOffsetReset => 'Two-page offset reset';

  @override
  String get commonBack => 'Back';

  @override
  String get readerOpening => 'Opening…';

  @override
  String get readerSettings => 'Reader Settings';

  @override
  String get readerEnterFullScreen => 'Enter Full Screen';

  @override
  String get readerExitFullScreen => 'Exit Full Screen';

  @override
  String get readerExit => 'Exit Reader';

  @override
  String get readerShowHelp => 'Show Help';

  @override
  String get readerPageQuality => 'Page Quality';

  @override
  String get readerQualityFast => 'Fast';

  @override
  String get readerQualitySmooth => 'Smooth';

  @override
  String get readerPageScaling => 'Page Scaling';

  @override
  String get readerFitPage => 'Fit to Window';

  @override
  String get readerFitWidth => 'Full Width';

  @override
  String get readerFitHeight => 'Full Height';

  @override
  String get readerFitOriginal => 'Original Size';

  @override
  String get readerFitCustom => 'Custom Zoom';

  @override
  String get readerDisplayMode => 'Page Layout';

  @override
  String get readerLayoutSingle => 'Single Page';

  @override
  String get readerLayoutSpread => 'Two-Page Spread';

  @override
  String get readerLayoutAuto => 'Automatic Layout';

  @override
  String get readerFirstPageCover => 'First Page Is Cover';

  @override
  String get readerSwapOffset => 'Swap Two-Page Offset';

  @override
  String get readerReadingFlow => 'Reading Flow';

  @override
  String get readerLtr => 'Left to Right';

  @override
  String get readerRtl => 'Right to Left';

  @override
  String get readerContinuous => 'Continuous Vertical';

  @override
  String get readerTurnSlide => 'Slide';

  @override
  String get readerTurnImmediate => 'Immediate';

  @override
  String get readerTurnDisabled => 'Disabled';

  @override
  String get readerBackground => 'Background Color';

  @override
  String get readerBgBlack => 'Black';

  @override
  String get readerBgWhite => 'White';

  @override
  String get readerBgCustom => 'Custom Color...';

  @override
  String get readerBgMedian => 'Sampling: Edge Median';

  @override
  String get readerBgVibrant => 'Sampling: Edge Vibrant';

  @override
  String get readerBgContrast => 'Sampling: Edge Contrast Frame';

  @override
  String get readerBgSmooth => 'Sampling: Edge Temporal Mean';

  @override
  String get readerBgGradient => 'Sampling: Edge 4-Way Gradient';

  @override
  String get readerBgClean => 'Sampling: Edge Clean Margin';

  @override
  String get readerBgVibe => 'Sampling: Vibe Solid';

  @override
  String get readerBgVibeGradient => 'Sampling: Vibe Gradient';

  @override
  String get readerBgTemporalVibe => 'Sampling: Temporal Vibe';

  @override
  String get readerDeYellow => 'Auto Contrast (De-Yellow)';

  @override
  String get readerExitTooltip => 'Exit Reader';

  @override
  String readerPagePlaceholder(int page) {
    return 'Page\n$page';
  }

  @override
  String get readerHelpTitle => 'Reader Controls';

  @override
  String get readerHelpNavigation => 'NAVIGATION';

  @override
  String get readerHelpPanTurn => 'Pan or Turn Page (LtR/RtL)';

  @override
  String get readerHelpPanNextPrev => 'Pan or Next / Prev Page';

  @override
  String get readerHelpStepPan => 'Step Pan or Next / Prev Page';

  @override
  String get readerHelpOverlays => 'Toggle UI Overlays';

  @override
  String get readerHelpInfo => 'Show Book Information';

  @override
  String get readerHelpMenu => 'Show Reader Settings Menu';

  @override
  String get readerHelpFirstLast => 'First / Last Page';

  @override
  String get readerHelpPrevNextBook => 'Previous / Next Book (Flow sensitive)';

  @override
  String get readerHelpSwipe => 'Page-turn (2-finger or mouse drag)';

  @override
  String get readerHelpFullscreen => 'Toggle Fullscreen';

  @override
  String get readerHelpZoomPan => 'ZOOM & PAN';

  @override
  String get readerHelpDynamicZoom => 'Dynamic Zoom';

  @override
  String get readerHelpPinch => 'Trackpad dynamic zoom';

  @override
  String get readerHelpStepZoom => 'Step Zoom';

  @override
  String get readerHelpResetZoom => 'Reset Zoom (Fit Page)';

  @override
  String get readerHelpCycleZoom => 'Cycle Zoom Levels';

  @override
  String get readerHelpDragPan => 'Pan when Zoomed In (mouse/2-finger)';

  @override
  String get readerHelpFlowLayout => 'FLOW & LAYOUT';

  @override
  String get readerHelpCycleFlow => 'Cycle Reading Flow (LtR > RtL > Cont)';

  @override
  String get readerHelpCycleDisplay =>
      'Cycle Display Mode (Single > Double > Auto)';

  @override
  String get readerHelpSwapOffset => 'Swap Two-Page Offset';

  @override
  String get readerHelpCycleFit =>
      'Cycle Fit Mode (Fit > Width > Height > 1:1)';

  @override
  String get readerHelpSmartScroll => 'SMART SCROLL';

  @override
  String get readerHelpFlowPan => 'Pan in flow direction, then page turn';

  @override
  String get readerHelpOppositePan => 'Pan opposite flow, then page turn';

  @override
  String get readerHelpBumper => 'Navigation bumper requires second press';

  @override
  String get keyLeftRightArrows => 'Left / Right';

  @override
  String get keyUpDown => 'Up / Down';

  @override
  String get keyEnterReturn => 'Enter / Return';

  @override
  String get keySwipeDrag => 'Swipe / Drag';

  @override
  String get keyCtrlWheel => 'Ctrl + Wheel';

  @override
  String get keyPinch => 'Pinch';

  @override
  String get keyDoubleClick => 'Double Click';

  @override
  String get keyDrag => 'Drag';

  @override
  String get keySpaceWheelDown => 'Space / Wheel Dn';

  @override
  String get keyShiftSpaceUp => 'Shift+Space / Up';

  @override
  String get keyPageEdge => 'Page Edge';

  @override
  String get readerNextComic => 'Next Comic';

  @override
  String get readerPreviousComic => 'Previous Comic';

  @override
  String get readerNoCover => 'No Cover';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsThemeMode => 'Theme';

  @override
  String get settingsUiScale => 'UI Scale';

  @override
  String get settingsSmaller => 'Smaller (Ctrl + -)';

  @override
  String get settingsLarger => 'Larger (Ctrl + +)';

  @override
  String get settingsInterfaceMode => 'Interface';

  @override
  String get keepModeTitle => 'Keep This Interface?';

  @override
  String keepModeMessage(int seconds) {
    return 'Switching back to TV in $seconds s.';
  }

  @override
  String get keepModeSwitchBack => 'Switch Back';

  @override
  String get keepModeKeep => 'Keep';

  @override
  String settingsModeAutomatic(String mode) {
    return 'Automatic ($mode)';
  }

  @override
  String get modeDesktop => 'Desktop';

  @override
  String get modeTouch => 'Touch';

  @override
  String get modeTv => 'TV';

  @override
  String get settingsUiSounds => 'Interface Sounds';

  @override
  String get soundOff => 'Off';

  @override
  String get soundImperceptible => 'Imperceptible';

  @override
  String get soundQuiet => 'Quiet';

  @override
  String get soundNormal => 'Normal';

  @override
  String get settingsLibraryFolder => 'Library Folder';

  @override
  String get settingsAllowNonComics =>
      'Allow downloading non-comic formats (e.g. EPUB/MOBI)';

  @override
  String get settingsDebug => 'Debug';

  @override
  String get settingsAdvanced => 'Advanced';

  @override
  String get settingsAlwaysCollapseMenu =>
      'Show \"Always Collapse\" in catalog group menus';

  @override
  String get settingsDebugZoom => 'Show zoom level in reader';

  @override
  String get settingsDebugBar => 'Show debug bar on catalog pages';

  @override
  String get settingsDebugLog => 'View recent log';

  @override
  String get settingsInputDiagnostics => 'Input diagnostics…';

  @override
  String get settingsMaintenance => 'Maintenance';

  @override
  String get settingsMaintenanceHint =>
      'Perform maintenance tasks to free up space or fix database issues:';

  @override
  String get settingsClearImageCache => 'Clear Image Cache';

  @override
  String get settingsImageCacheCleared => 'Image cache cleared!';

  @override
  String get settingsClearDataCache => 'Clear Data Cache';

  @override
  String get settingsDataCacheCleared => 'Data cache cleared!';

  @override
  String get settingsWipeLibrary => 'Wipe Library DB';

  @override
  String get settingsWipeLibraryMessage =>
      'Are you sure you want to reset the local library database?\n\nWARNING: This will permanently wipe all reading progress for local comics. The database will be rebuilt automatically next time you visit the Library.';

  @override
  String get settingsWipe => 'Wipe';

  @override
  String get settingsLibraryWiped => 'Local library database has been cleared.';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsAppDescription =>
      'A comic browser/streamer/downloader/reader for OPDS catalogs';

  @override
  String get settingsProjectHome => 'Project Home on GitHub';

  @override
  String get settingsLicenses => 'Open-Source Licences';

  @override
  String get themeLight => 'Classic Light';

  @override
  String get themeDark => 'Classic Dark';

  @override
  String get themeOled => 'Black';

  @override
  String get themeBlue => 'Blue Dark';

  @override
  String get themeLightBlue => 'Blue Light';

  @override
  String get folderChange => 'Change Folder...';

  @override
  String get folderWhere => 'Where is it?';

  @override
  String get folderFilesBefore => 'The library is in the Files app, under';

  @override
  String get folderFilesLocation => 'On My iPad (or iPhone) › ComicCatcher';

  @override
  String get folderFilesAfter =>
      'Comics you download are saved there, and you can also copy your own in with the Files app.';

  @override
  String get commonOk => 'OK';

  @override
  String get commonSave => 'Save';

  @override
  String folderUpdated(String name) {
    return 'Library folder updated to: $name';
  }

  @override
  String get folderChoose => 'Choose Folder...';

  @override
  String get folderChooseHint =>
      'The library is in the app\'s private storage, which other apps can\'t reach. Choose a folder to read your comics from; downloads will go there too.';

  @override
  String get storageTitle => 'Comics in App Storage';

  @override
  String storageComics(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comics',
      one: '1 comic',
    );
    return '$_temp0 ($size)';
  }

  @override
  String storageMessage(int count, String comics, String folder) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$comics are in the app\'s private storage, which other apps can\'t reach and which is deleted when the app is uninstalled.\n\nMove them to $folder?',
      one:
          '$comics is in the app\'s private storage, which other apps can\'t reach and which is deleted when the app is uninstalled.\n\nMove it to $folder?',
    );
    return '$_temp0';
  }

  @override
  String get storageMove => 'Move';

  @override
  String get storageLeave => 'Leave';

  @override
  String storageMoving(int done, int total) {
    return 'Moving $done of $total...';
  }

  @override
  String get storageDeleting => 'Deleting...';

  @override
  String storageMoved(String comics, String folder) {
    return 'Moved $comics to $folder';
  }

  @override
  String storageDeleted(String comics) {
    return 'Deleted $comics';
  }

  @override
  String storageStopped(int done, int total, String error) {
    return 'Stopped after $done of $total: $error';
  }

  @override
  String storageLeft(int count, String size) {
    return 'Comics left in app storage: $count ($size)';
  }

  @override
  String get storageMoveOrDelete => 'Move or Delete...';

  @override
  String get colorSelect => 'Select Color';

  @override
  String get colorHex => 'Hex';

  @override
  String get downloadsTitle => 'Downloads';

  @override
  String get downloadsClearCompleted => 'Clear Completed';

  @override
  String get downloadsNone => 'No active downloads';

  @override
  String get downloadsCancel => 'Cancel Download';

  @override
  String get downloadsRemove => 'Remove from list';

  @override
  String get tvSetupTitle => 'Set Up from Another Device';

  @override
  String get tvSetupHowTo =>
      'On a phone or computer on the same network, scan the code or open:';

  @override
  String get tvSetupNoNetwork => 'This device isn\'t on a network.';

  @override
  String get tvSetupStarting => 'Starting…';

  @override
  String get tvSetupAccept => 'Accept';

  @override
  String get tvSetupReject => 'Reject';

  @override
  String tvSetupAdd(String name, String url) {
    return 'Add the catalog \"$name\" ($url)?';
  }

  @override
  String tvSetupSave(String name) {
    return 'Save the changes to \"$name\"?';
  }

  @override
  String tvSetupSaveRenamed(String name, String newName) {
    return 'Save the changes to \"$name\" (renamed \"$newName\")?';
  }

  @override
  String tvSetupDelete(String name) {
    return 'Delete the catalog \"$name\"?';
  }

  @override
  String get connectionSuccess => 'SUCCESS';

  @override
  String get connectionFailed => 'CONNECTION FAILED';

  @override
  String get headerMore => 'More';

  @override
  String get helpDefaultTitle => 'Controls';

  @override
  String get helpGlobalNavigation => 'GLOBAL NAVIGATION';

  @override
  String get helpJumpCatalogs => 'Jump to Catalogs list';

  @override
  String get helpJumpLibrary => 'Jump to Library';

  @override
  String get helpAdjustScale => 'Adjust UI scaling';

  @override
  String get helpResetScale => 'Reset UI scaling';

  @override
  String get helpFullscreen => 'Toggle fullscreen';

  @override
  String get helpRefresh => 'Refresh the current view';

  @override
  String get helpQuit => 'Quit application';

  @override
  String get helpHelp => 'HELP';

  @override
  String get helpToggle => 'Toggle this help popover';

  @override
  String get helpClose => 'Click anywhere or press any key to close';

  @override
  String get helpKeyboardCursor => 'KEYBOARD CURSOR';

  @override
  String get helpCursorMove =>
      'Enter cursor mode and move across visible cards';

  @override
  String get helpCursorOpen => 'Open focused card';

  @override
  String get helpCursorMenu => 'Open focused card menu';

  @override
  String get helpCursorSelect => 'Toggle bulk-selection on focused card';

  @override
  String get helpCursorExit => 'Exit cursor mode';

  @override
  String get helpViewControls => 'VIEW CONTROLS';

  @override
  String get helpToggleLabels => 'Toggle item labels';

  @override
  String get helpCardSize => 'Larger / smaller cards';

  @override
  String get helpSelectMode => 'Toggle bulk-selection mode';

  @override
  String get helpToggleSections => 'Toggle all sections (expand/collapse)';

  @override
  String get helpToggleSection => 'Toggle active section';

  @override
  String get helpFollowLink => 'Follow section link (e.g. See All)';

  @override
  String get keyCtrlArrows => 'Ctrl + Arrows';

  @override
  String get keyMenu => 'Menu / Shift+F10';

  @override
  String get keySpace => 'Space';

  @override
  String get keyEscMouseOther => 'Esc / Mouse / Other key';

  @override
  String get cardLoading => 'Loading';

  @override
  String get connectionGotIt => 'Got it';

  @override
  String downloadStarted(String title) {
    return 'Started download of \"$title\"';
  }

  @override
  String get libraryMiscGroup => 'Miscellaneous';

  @override
  String libraryMiscGroupCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Miscellaneous',
    );
    return '$_temp0';
  }

  @override
  String setupPageApp(String device) {
    return 'ComicCatcher on $device';
  }

  @override
  String get setupPageCatalogs => 'Catalogs';

  @override
  String get setupPageNone => 'None yet.';

  @override
  String get setupPageAdd => 'Add a catalog';

  @override
  String setupPageAsksChange(String app) {
    return '$app asks before any change is made.';
  }

  @override
  String setupPageEditTitle(String name) {
    return 'Edit $name';
  }

  @override
  String get setupPageName => 'Name';

  @override
  String get setupPageAddress => 'Address (URL)';

  @override
  String get setupPageMethod => 'Method';

  @override
  String get setupPageAuthNone => 'None';

  @override
  String get setupPageAuthBasic => 'Username and password';

  @override
  String get setupPageAuthToken => 'Token';

  @override
  String get setupPageAuthApiKey => 'API key';

  @override
  String get setupPageUsername => 'Username';

  @override
  String get setupPagePassword => 'Password';

  @override
  String get setupPageUnchanged => '(unchanged)';

  @override
  String get setupPageVerify => 'Check the server\'s certificate';

  @override
  String get setupPageSkip => 'Skip the book details screen';

  @override
  String get setupPagePaging => 'Paging';

  @override
  String get setupPageScrolled => 'Scrolled';

  @override
  String get setupPagePaged => 'Paged';

  @override
  String get setupPageHeaders => 'Custom headers (one \"Name: value\" a line)';

  @override
  String get setupPageSend => 'Send to ComicCatcher';

  @override
  String setupPageAsksSave(String app) {
    return '$app asks before saving.';
  }

  @override
  String get setupPageBack => 'Back to the list';

  @override
  String get setupPageDone => 'Done';

  @override
  String get setupPageNotDone => 'Not done';

  @override
  String get setupPageNeedsNameUrl => 'A catalog needs a name and an address.';

  @override
  String setupPageDeclined(String app) {
    return 'Not saved: the change was declined in $app.';
  }

  @override
  String setupPageSaved(String name) {
    return 'Saved: \"$name\".';
  }

  @override
  String setupPageDeleted(String name) {
    return 'Deleted: \"$name\".';
  }

  @override
  String get feedFallbackPage => 'Feed';

  @override
  String get feedFallbackBrowse => 'Browse';

  @override
  String get feedFallbackPublications => 'Publications';

  @override
  String get feedFallbackGroup => 'Group';

  @override
  String get feedFallbackUp => 'Up';

  @override
  String get feedFallbackUntitled => 'Untitled';

  @override
  String get feedFallbackUnknown => 'Unknown';

  @override
  String get libraryNoSeries => 'Standalone';

  @override
  String get libraryUnknownPublisher => 'Unknown Publisher';

  @override
  String get libraryUnknownWriter => 'Unknown Writer';

  @override
  String get libraryUnknownArtist => 'Unknown Artist';

  @override
  String get libraryUnknownComic => 'Unknown Comic';

  @override
  String get libraryScanStarting => 'Starting scan...';

  @override
  String get libraryScanDiscovering => 'Discovering files...';

  @override
  String libraryScanUpdated(int current, int total) {
    return 'Updated $current/$total...';
  }

  @override
  String settingsBuild(String commit) {
    return 'Build $commit';
  }

  @override
  String get settingsDevelopmentBuild => 'Development build';

  @override
  String connectionConnected(String url, int status) {
    return 'Connected successfully to $url.\nStatus Code: $status';
  }

  @override
  String connectionStatus(int status) {
    return 'Server returned status $status';
  }

  @override
  String connectionError(String detail) {
    return 'Error: $detail';
  }

  @override
  String get connectionCloudflare =>
      'This server is protected by a Cloudflare browser check that OPDS apps can\'t pass.';

  @override
  String get storageAppPrivate => 'App storage (private)';

  @override
  String get storageAppInFiles => 'App storage (in Files)';

  @override
  String get libraryViewGrid => 'All Comics';

  @override
  String get libraryViewBySeries => 'Grouped by Series';

  @override
  String get libraryViewByPublisher => 'Grouped by Publisher';

  @override
  String get libraryViewByWriter => 'Grouped by Writer';

  @override
  String get libraryViewByArtist => 'Grouped by Artist';

  @override
  String get libraryViewFiles => 'Files';

  @override
  String get readerSectionReading => 'Reading';

  @override
  String get readerSectionAppearance => 'Appearance';

  @override
  String get readerSectionPageTurning => 'Page Turning';

  @override
  String get viewSectionGeneral => 'General';

  @override
  String get viewSectionCards => 'Cards';

  @override
  String get viewSectionCatalog => 'This catalog';

  @override
  String get librarySectionView => 'View';

  @override
  String get librarySectionSort => 'Sort';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionLibrary => 'Library';

  @override
  String get settingsStartupAnimation => 'Startup Animation';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageAutomatic => 'Automatic';

  @override
  String get settingsSectionOther => 'Other';

  @override
  String get settingsStorage => 'Storage';

  @override
  String storageUsedByApp(String size) {
    return 'Used by the app: $size';
  }

  @override
  String storageCovers(String size) {
    return 'Thumbnails $size';
  }

  @override
  String storageDatabase(String size) {
    return 'Database $size';
  }

  @override
  String storageOther(String size) {
    return 'Log and icons $size';
  }

  @override
  String storageLibrary(String size) {
    return 'Comics $size';
  }

  @override
  String storageRecentlyDeleted(String size) {
    return 'Recently Deleted (in Files) $size';
  }

  @override
  String storageFreeOf(String free, String total) {
    return '$free free of $total';
  }

  @override
  String themeServerDark(String server) {
    return '$server Dark';
  }

  @override
  String themeServerLight(String server) {
    return '$server Light';
  }

  @override
  String libraryFolderUsage(int count, String size) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString files',
      one: '1 file',
    );
    return '$_temp0 · $size';
  }

  @override
  String get readerClip => 'Clip & Share';

  @override
  String get readerClipHint => 'Drag to draw a box';

  @override
  String get readerClipConfirm => 'Clip';

  @override
  String readerClipSize(int width, int height) {
    return '$width × $height pixels';
  }

  @override
  String get readerClipShare => 'Share';

  @override
  String get readerClipCopy => 'Copy';

  @override
  String get readerClipSave => 'Save As…';

  @override
  String get readerClipCopied => 'Copied to the clipboard';

  @override
  String get readerClipCopyFailed => 'Couldn\'t copy the image';

  @override
  String readerClipSaved(String path) {
    return 'Saved to $path';
  }

  @override
  String get settingsStartScreen => 'Startup Screen';

  @override
  String get settingsStartLastVisited => 'Last Visited';

  @override
  String get settingsStartCatalogList => 'Catalog List';

  @override
  String get settingsSectionStartup => 'Startup';

  @override
  String get catalogsImportOffer => 'Import catalogs from ComicCatcher 0.7';

  @override
  String get catalogsImportTitle => 'Import from ComicCatcher 0.7';

  @override
  String catalogsImportCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count catalogs',
      one: '1 catalog',
    );
    return '$_temp0, with their sign-ins and searches.';
  }

  @override
  String get catalogsImportLibrary => 'Use its library folder?';

  @override
  String get catalogsImportAction => 'Import';

  @override
  String get uploadPageTitle => 'Add Comics';

  @override
  String get uploadPageChoose => 'Comic files (CBZ, CBR, CB7, CBT or PDF)';

  @override
  String get uploadPageSend => 'Send';

  @override
  String get uploadPageWaiting => 'Waiting…';

  @override
  String uploadPageAdded(String name) {
    return 'Added to the library as $name';
  }

  @override
  String uploadPageNotComic(String name) {
    return '$name isn\'t a comic file (CBZ, CBR, CB7, CBT or PDF).';
  }

  @override
  String get uploadPageFailed => 'Couldn\'t send it.';

  @override
  String uploadPageNote(String app) {
    return 'The files go straight into the library of $app, while its screen for this is open.';
  }

  @override
  String get tvUploadTitle => 'Add Comics from Another Device';

  @override
  String get tvUploadAbout =>
      'Comic files sent from that page are added to the library while this screen is open.';

  @override
  String get tvUploadAdded => 'Added';

  @override
  String get tvPageHttps => 'Use Encrypted Connection';

  @override
  String get tvPageUnencrypted =>
      'No encryption. Data sent using that page will cross your home network unencrypted.';

  @override
  String get tvPageEncrypted =>
      'Encryption enabled. The first time a browser goes to that page, it will warn about this device. Choose to continue (often under Advanced).';

  @override
  String popoverAppliesToSelected(int count) {
    return 'Applies to the $count selected';
  }

  @override
  String get catalogKindOpds2 => 'OPDS 2.0 catalog';

  @override
  String get catalogKindOpds12 => 'OPDS 1.2 catalog';

  @override
  String get catalogNeedsOpds2 => 'Needs an OPDS 2.0 catalog';

  @override
  String get viewLayout => 'Layout';

  @override
  String get viewLayoutCards => 'Cards';

  @override
  String get viewLayoutMixed => 'Mixed';

  @override
  String get viewLayoutLists => 'Lists';

  @override
  String get viewLayoutMixedDetail => 'Lists for navigation, cards for books';
}
