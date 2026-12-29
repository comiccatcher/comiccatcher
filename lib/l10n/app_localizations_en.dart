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
  String get libraryViewPreferences => 'View Preferences';

  @override
  String get libraryDeleteSelected => 'Delete Selected';

  @override
  String get libraryEmpty => 'Your library is empty';

  @override
  String get libraryEmptyHint =>
      'Tap the scan icon above to search your library folder.';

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
  String get libraryFileMode => 'File Mode';

  @override
  String get libraryGridMode => 'Grid Mode';

  @override
  String get libraryGroupMode => 'Group Mode';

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
  String get commonReset => 'Reset';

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
  String get browserFilterSort => 'Filter and sort';

  @override
  String get browserViewOptions => 'View options';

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
  String get viewExpandAll => 'Expand all';

  @override
  String get viewCollapseAll => 'Collapse all';

  @override
  String get crumbHome => 'Home';

  @override
  String get crumbBackHome => 'Back to Catalog Home';

  @override
  String get crumbJumpStart => 'Jump back to Start';

  @override
  String get selectMode => 'Select Mode';
}
