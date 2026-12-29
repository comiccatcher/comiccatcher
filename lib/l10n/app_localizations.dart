import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The navigation rail's (or bar's) item for the library of downloaded comics.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// The navigation item for the OPDS catalogs (servers).
  ///
  /// In en, this message translates to:
  /// **'Catalogs'**
  String get navCatalogs;

  /// The navigation item for the settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// A button or menu item that deletes something.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Confirms a question.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYes;

  /// Declines a question.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNo;

  /// A card's button that opens the comic's details page.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get commonDetails;

  /// A card's button that starts selecting cards for a bulk action.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get commonSelect;

  /// Marks comics as read.
  ///
  /// In en, this message translates to:
  /// **'Mark Read'**
  String get commonMarkRead;

  /// Marks comics as unread.
  ///
  /// In en, this message translates to:
  /// **'Mark Unread'**
  String get commonMarkUnread;

  /// Opens every collapsed section.
  ///
  /// In en, this message translates to:
  /// **'Expand All'**
  String get commonExpandAll;

  /// Collapses every section.
  ///
  /// In en, this message translates to:
  /// **'Collapse All'**
  String get commonCollapseAll;

  /// The library screen's title in its top bar.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get libraryTitle;

  /// The title of the library's keyboard help sheet.
  ///
  /// In en, this message translates to:
  /// **'Library Controls'**
  String get libraryHelpTitle;

  /// Help: what the layout key does.
  ///
  /// In en, this message translates to:
  /// **'Cycle layout (Folders, Grouped, Grid)'**
  String get libraryHelpLayout;

  /// Help: what the bulk-action key does.
  ///
  /// In en, this message translates to:
  /// **'Perform bulk action (Delete)'**
  String get libraryHelpBulk;

  /// Help: what the G key does.
  ///
  /// In en, this message translates to:
  /// **'Cycle grouping mode (Series, Publisher, Writer, Artist)'**
  String get libraryHelpGrouping;

  /// Help: what the R key does.
  ///
  /// In en, this message translates to:
  /// **'Mark selection as read'**
  String get libraryHelpMarkRead;

  /// Help: what the U key does.
  ///
  /// In en, this message translates to:
  /// **'Mark selection as unread'**
  String get libraryHelpMarkUnread;

  /// Help: what the Esc key does.
  ///
  /// In en, this message translates to:
  /// **'Leave selection, or go up a folder'**
  String get libraryHelpEscape;

  /// Searches the library folder for comics (a button and its tooltip).
  ///
  /// In en, this message translates to:
  /// **'Scan Library'**
  String get libraryScan;

  /// Tooltip of the button that opens the library's view menu.
  ///
  /// In en, this message translates to:
  /// **'View Preferences'**
  String get libraryViewPreferences;

  /// Select mode: deletes the selected comics.
  ///
  /// In en, this message translates to:
  /// **'Delete Selected'**
  String get libraryDeleteSelected;

  /// Shown when the library has no comics.
  ///
  /// In en, this message translates to:
  /// **'Your library is empty'**
  String get libraryEmpty;

  /// Shown under libraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tap the scan icon above to search your library folder.'**
  String get libraryEmptyHint;

  /// The library folder's location, under libraryEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Folder: {path}'**
  String libraryFolder(String path);

  /// Folder view: a folder with no comics.
  ///
  /// In en, this message translates to:
  /// **'This folder is empty'**
  String get libraryFolderEmpty;

  /// A group's menu: marks its comics as read.
  ///
  /// In en, this message translates to:
  /// **'Mark Group as Read'**
  String get libraryMarkGroupRead;

  /// A group's menu: marks its comics as unread.
  ///
  /// In en, this message translates to:
  /// **'Mark Group as Unread'**
  String get libraryMarkGroupUnread;

  /// A group's menu: deletes its comics.
  ///
  /// In en, this message translates to:
  /// **'Delete Group'**
  String get libraryDeleteGroup;

  /// Title of the dialog asking before a group is deleted.
  ///
  /// In en, this message translates to:
  /// **'Confirm Deletion'**
  String get libraryConfirmDeletion;

  /// Asks before a group (e.g. a series) is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete all comics in \"{group}\"? This will remove the files permanently.'**
  String libraryDeleteGroupMessage(String group);

  /// The library could not be read; error is the technical reason.
  ///
  /// In en, this message translates to:
  /// **'Error loading library: {error}'**
  String libraryLoadError(String error);

  /// Shown while the library folder is scanned.
  ///
  /// In en, this message translates to:
  /// **'Scanning Library...'**
  String get libraryScanning;

  /// Scan progress: comics scanned out of all found.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String libraryScanProgress(int current, int total);

  /// Title of the dialog asking before one comic is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete Comic'**
  String get libraryDeleteComic;

  /// Asks before one comic is deleted; title is the comic's title or libraryThisComic.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete {title} from disk and library?'**
  String libraryDeleteComicMessage(String title);

  /// Stands for a comic with no title in libraryDeleteComicMessage.
  ///
  /// In en, this message translates to:
  /// **'this comic'**
  String get libraryThisComic;

  /// View menu: shows titles under the covers.
  ///
  /// In en, this message translates to:
  /// **'Show Labels'**
  String get libraryShowLabels;

  /// View menu: groups comics without the grouping field together.
  ///
  /// In en, this message translates to:
  /// **'Misc Grouping'**
  String get libraryMiscGrouping;

  /// View menu: the folder layout.
  ///
  /// In en, this message translates to:
  /// **'File Mode'**
  String get libraryFileMode;

  /// View menu: one grid of all comics.
  ///
  /// In en, this message translates to:
  /// **'Grid Mode'**
  String get libraryGridMode;

  /// View menu: comics in groups (by series etc.).
  ///
  /// In en, this message translates to:
  /// **'Group Mode'**
  String get libraryGroupMode;

  /// View menu: the submenu of layouts.
  ///
  /// In en, this message translates to:
  /// **'View Mode'**
  String get libraryViewMode;

  /// View menu: the cards' size.
  ///
  /// In en, this message translates to:
  /// **'Card Size'**
  String get libraryCardSize;

  /// Tooltip: makes cards smaller; Shift+Z is the key.
  ///
  /// In en, this message translates to:
  /// **'Smaller cards (Shift+Z)'**
  String get librarySmallerCards;

  /// Tooltip: makes cards larger; Z is the key.
  ///
  /// In en, this message translates to:
  /// **'Larger cards (Z)'**
  String get libraryLargerCards;

  /// A comic's series (grouping or label choice).
  ///
  /// In en, this message translates to:
  /// **'Series'**
  String get librarySeries;

  /// A comic's publisher (grouping choice).
  ///
  /// In en, this message translates to:
  /// **'Publisher'**
  String get libraryPublisher;

  /// A comic's writer (grouping choice).
  ///
  /// In en, this message translates to:
  /// **'Writer'**
  String get libraryWriter;

  /// A comic's artist (grouping choice).
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get libraryArtist;

  /// View menu: the submenu of grouping choices.
  ///
  /// In en, this message translates to:
  /// **'Group By'**
  String get libraryGroupBy;

  /// Label focus choice: the comic's own title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get libraryTitleLabel;

  /// View menu: what a card's label shows first.
  ///
  /// In en, this message translates to:
  /// **'Label Focus'**
  String get libraryLabelFocus;

  /// Sort choice: alphabetical.
  ///
  /// In en, this message translates to:
  /// **'A-Z'**
  String get librarySortAlpha;

  /// Sort choice.
  ///
  /// In en, this message translates to:
  /// **'Date Added'**
  String get libraryDateAdded;

  /// Sort choice.
  ///
  /// In en, this message translates to:
  /// **'Publication Date'**
  String get libraryPublicationDate;

  /// Sort choice.
  ///
  /// In en, this message translates to:
  /// **'Last Read'**
  String get libraryLastRead;

  /// View menu: the submenu of sort choices.
  ///
  /// In en, this message translates to:
  /// **'Sort By'**
  String get librarySortBy;

  /// Sort direction choice.
  ///
  /// In en, this message translates to:
  /// **'Ascending'**
  String get libraryAscending;

  /// Sort direction choice.
  ///
  /// In en, this message translates to:
  /// **'Descending'**
  String get libraryDescending;

  /// View menu: the submenu of sort directions.
  ///
  /// In en, this message translates to:
  /// **'Sort Direction'**
  String get librarySortDirection;

  /// Title of the dialog asking before selected comics are deleted.
  ///
  /// In en, this message translates to:
  /// **'Confirm Bulk Delete'**
  String get libraryBulkDelete;

  /// Asks before the selected comics are deleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Are you sure you want to permanently delete 1 comic?} other{Are you sure you want to permanently delete {count} comics?}}\nThis action cannot be undone and will delete the files from your disk.'**
  String libraryBulkDeleteMessage(int count);

  /// A button that closes a dialog without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// A menu item that edits something.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// Help: the keyboard's arrow keys, as a key name.
  ///
  /// In en, this message translates to:
  /// **'Arrows'**
  String get keyArrows;

  /// The catalog list's title in its top bar.
  ///
  /// In en, this message translates to:
  /// **'Catalogs'**
  String get catalogsTitle;

  /// The title of the catalog list's keyboard help sheet.
  ///
  /// In en, this message translates to:
  /// **'Catalog Selection Controls'**
  String get catalogsHelpTitle;

  /// A heading (in capitals) in the catalog list's keyboard help.
  ///
  /// In en, this message translates to:
  /// **'FEED LIST'**
  String get catalogsHelpSection;

  /// Help: what the arrow keys do in the catalog list.
  ///
  /// In en, this message translates to:
  /// **'Navigate catalogs'**
  String get catalogsHelpNavigate;

  /// Help: what Enter does in the catalog list.
  ///
  /// In en, this message translates to:
  /// **'Open focused catalog'**
  String get catalogsHelpOpen;

  /// Help: what the A key does in the catalog list.
  ///
  /// In en, this message translates to:
  /// **'Add a new OPDS catalog'**
  String get catalogsHelpAdd;

  /// Adds a catalog (a button, and the + button's tooltip).
  ///
  /// In en, this message translates to:
  /// **'Add Catalog'**
  String get catalogsAdd;

  /// Shown when there are no catalogs.
  ///
  /// In en, this message translates to:
  /// **'No catalogs added yet.'**
  String get catalogsEmpty;

  /// Shown under catalogsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Tap the + button to add a new OPDS catalog.'**
  String get catalogsEmptyHint;

  /// The catalog list could not be read; error is the technical reason.
  ///
  /// In en, this message translates to:
  /// **'Error loading catalogs: {error}'**
  String catalogsLoadError(String error);

  /// Tooltip of a catalog's menu button.
  ///
  /// In en, this message translates to:
  /// **'Catalog options'**
  String get catalogMenuTooltip;

  /// Title of the dialog adding a catalog.
  ///
  /// In en, this message translates to:
  /// **'Add New Catalog'**
  String get catalogAddTitle;

  /// Title of the dialog editing a catalog.
  ///
  /// In en, this message translates to:
  /// **'Edit Catalog'**
  String get catalogEditTitle;

  /// A heading in the catalog dialog: the server's address and sign-in.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get catalogConnection;

  /// The catalog's name (a text field).
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get catalogName;

  /// The catalog's name was left empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a name'**
  String get catalogNameRequired;

  /// The catalog's web address (a text field).
  ///
  /// In en, this message translates to:
  /// **'URL'**
  String get catalogUrl;

  /// The catalog's address was left empty.
  ///
  /// In en, this message translates to:
  /// **'Please enter a URL'**
  String get catalogUrlRequired;

  /// The catalog's address is not a full web address.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid URL'**
  String get catalogUrlInvalid;

  /// How the app signs in to the catalog (a choice).
  ///
  /// In en, this message translates to:
  /// **'Authentication'**
  String get catalogAuthentication;

  /// Authentication choice: no sign-in.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get catalogAuthNone;

  /// Authentication choice.
  ///
  /// In en, this message translates to:
  /// **'Username / Password'**
  String get catalogAuthBasic;

  /// Authentication choice: an access token (a technical term).
  ///
  /// In en, this message translates to:
  /// **'Bearer Token'**
  String get catalogAuthBearer;

  /// Authentication choice, and its text field: the server's API key.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get catalogAuthApiKey;

  /// A text field.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get catalogUsername;

  /// A text field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get catalogPassword;

  /// The access token's text field.
  ///
  /// In en, this message translates to:
  /// **'Token'**
  String get catalogToken;

  /// A checkbox: check the server's security certificate.
  ///
  /// In en, this message translates to:
  /// **'Verify SSL Certificates'**
  String get catalogVerifySsl;

  /// Tooltip of catalogVerifySsl.
  ///
  /// In en, this message translates to:
  /// **'Uncheck if the server uses a self-signed or invalid certificate.'**
  String get catalogVerifySslHint;

  /// A text field: extra HTTP headers sent to the server.
  ///
  /// In en, this message translates to:
  /// **'Custom Headers'**
  String get catalogCustomHeaders;

  /// The example in catalogCustomHeaders. Keep the header names (Header-Name, User-Agent) as they are.
  ///
  /// In en, this message translates to:
  /// **'Header-Name: Value (one per line)\ne.g. User-Agent: Foliate/3.3.0'**
  String get catalogCustomHeadersHint;

  /// Shown on the test button while the connection is tested.
  ///
  /// In en, this message translates to:
  /// **'Testing...'**
  String get catalogTesting;

  /// Tries to reach the catalog with the settings entered.
  ///
  /// In en, this message translates to:
  /// **'Test Connection'**
  String get catalogTestConnection;

  /// A heading in the catalog dialog: how the catalog is browsed.
  ///
  /// In en, this message translates to:
  /// **'Browsing'**
  String get catalogBrowsing;

  /// How a catalog's long lists are shown (a choice).
  ///
  /// In en, this message translates to:
  /// **'Paging Style'**
  String get catalogPagingStyle;

  /// Paging choice: one long scrolled list.
  ///
  /// In en, this message translates to:
  /// **'Continuous / Scrolled'**
  String get catalogPagingScrolled;

  /// Paging choice: page by page.
  ///
  /// In en, this message translates to:
  /// **'Paged Navigation'**
  String get catalogPagingPaged;

  /// A checkbox: open a book's reader straight from the catalog.
  ///
  /// In en, this message translates to:
  /// **'Skip book details screen'**
  String get catalogSkipDetail;

  /// Saves the edited catalog.
  ///
  /// In en, this message translates to:
  /// **'Save Catalog'**
  String get catalogSave;

  /// Title of the dialog asking before a catalog is deleted.
  ///
  /// In en, this message translates to:
  /// **'Delete Catalog'**
  String get catalogDeleteTitle;

  /// Asks before a catalog is deleted.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete the catalog \"{name}\"?'**
  String catalogDeleteMessage(String name);

  /// Tries again after an error.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Loads the view again (a menu item and the header button's tooltip).
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get commonRefresh;

  /// Puts a setting back to its default.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get commonReset;

  /// A number of items (cards, e.g. books or folders), as in the selection bar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemCount(int count);

  /// The title of the catalog browser's keyboard help sheet.
  ///
  /// In en, this message translates to:
  /// **'Browser Controls'**
  String get browserHelpTitle;

  /// Help: what the layout key does in the catalog browser.
  ///
  /// In en, this message translates to:
  /// **'Cycle layout / paging mode'**
  String get browserHelpLayout;

  /// Help: what the bulk-action key does in the catalog browser.
  ///
  /// In en, this message translates to:
  /// **'Perform bulk action (Download)'**
  String get browserHelpBulk;

  /// Shown briefly while scrolling a long catalog list.
  ///
  /// In en, this message translates to:
  /// **'Item {item} of {total} · Page {page}'**
  String browserPosition(int item, int total, int page);

  /// Opens the catalog's filter and sort choices (a menu item and tooltip).
  ///
  /// In en, this message translates to:
  /// **'Filter and sort'**
  String get browserFilterSort;

  /// Opens the view options (a menu item and tooltip).
  ///
  /// In en, this message translates to:
  /// **'View options'**
  String get browserViewOptions;

  /// The catalog page could not be loaded (no reason given).
  ///
  /// In en, this message translates to:
  /// **'Failed to load catalog page'**
  String get browserLoadError;

  /// Title of the message when no selected item can be downloaded.
  ///
  /// In en, this message translates to:
  /// **'No Downloads Available'**
  String get browserNoDownloads;

  /// None of the selected items can be downloaded.
  ///
  /// In en, this message translates to:
  /// **'None of the selected items have acquisition links.'**
  String get browserNoDownloadsMessage;

  /// Title of the dialog asking before downloading the selected items.
  ///
  /// In en, this message translates to:
  /// **'Confirm Bulk Download'**
  String get browserBulkDownload;

  /// Asks before downloading; items is itemCount (e.g. "3 items").
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to download {items}?'**
  String browserBulkDownloadMessage(String items);

  /// Paged mode: the page being loaded, of all.
  ///
  /// In en, this message translates to:
  /// **'Page {page} (of {total})'**
  String pagingLoadingOf(int page, int total);

  /// Paged mode: the page being loaded (the total unknown).
  ///
  /// In en, this message translates to:
  /// **'Loading Page {page}…'**
  String pagingLoading(int page);

  /// Paged mode: the page shown, of all.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {total}'**
  String pagingPageOf(int page, int total);

  /// Paged mode: the page shown (the total unknown).
  ///
  /// In en, this message translates to:
  /// **'Page {page}'**
  String pagingPage(int page);

  /// Paged mode: tooltip.
  ///
  /// In en, this message translates to:
  /// **'First page'**
  String get pagingFirst;

  /// Paged mode: tooltip.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get pagingPrevious;

  /// Paged mode: tooltip.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get pagingNext;

  /// Paged mode: tooltip.
  ///
  /// In en, this message translates to:
  /// **'Last page'**
  String get pagingLast;

  /// A catalog's tab for browsing it.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get feedBrowseTab;

  /// A catalog's tab for searching it; also the header button's tooltip.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get feedSearchTab;

  /// Tooltip: closes the Search tab.
  ///
  /// In en, this message translates to:
  /// **'Close Search'**
  String get feedCloseTabs;

  /// A heading (in capitals) in the catalog's keyboard help.
  ///
  /// In en, this message translates to:
  /// **'FEED CONTROLS'**
  String get feedControlsHelpSection;

  /// Help: what Ctrl + B does.
  ///
  /// In en, this message translates to:
  /// **'Switch to Browse tab'**
  String get feedControlsHelpBrowse;

  /// Help: what / does.
  ///
  /// In en, this message translates to:
  /// **'Switch to Search tab'**
  String get feedControlsHelpSearch;

  /// View options: the cards' size.
  ///
  /// In en, this message translates to:
  /// **'Card size'**
  String get viewCardSize;

  /// View options: how the catalog's pages are shown.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get viewDisplay;

  /// View options: one long scrolled list.
  ///
  /// In en, this message translates to:
  /// **'Scrolled'**
  String get viewScrolled;

  /// View options: page by page.
  ///
  /// In en, this message translates to:
  /// **'Paged'**
  String get viewPaged;

  /// View options: titles under the covers.
  ///
  /// In en, this message translates to:
  /// **'Show labels'**
  String get viewShowLabels;

  /// View options: the trail of pages opened, under the header.
  ///
  /// In en, this message translates to:
  /// **'Show path bar'**
  String get viewShowPathBar;

  /// View options: opens every collapsed section.
  ///
  /// In en, this message translates to:
  /// **'Expand all'**
  String get viewExpandAll;

  /// View options: collapses every section.
  ///
  /// In en, this message translates to:
  /// **'Collapse all'**
  String get viewCollapseAll;

  /// The catalog's start page, in the trail of pages.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get crumbHome;

  /// Tooltip: goes back to the catalog's start page.
  ///
  /// In en, this message translates to:
  /// **'Back to Catalog Home'**
  String get crumbBackHome;

  /// Tooltip: goes back to the trail's first page.
  ///
  /// In en, this message translates to:
  /// **'Jump back to Start'**
  String get crumbJumpStart;

  /// Starts selecting cards for a bulk action (a menu item and tooltip).
  ///
  /// In en, this message translates to:
  /// **'Select Mode'**
  String get selectMode;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
