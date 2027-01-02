import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';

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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('pt'),
  ];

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

  /// A group header menu item, checked when on: the group (by its name) starts collapsed on every page of this catalog.
  ///
  /// In en, this message translates to:
  /// **'Always Collapse in This Catalog'**
  String get groupAlwaysCollapse;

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
  /// **'View Options'**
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

  /// The empty library in TV mode. {icon} is replaced by the header's Add Comics from Another Device button icon (a QR code).
  ///
  /// In en, this message translates to:
  /// **'Download comics from your configured catalogs, or send files from a phone or computer using the {icon} button above.'**
  String libraryEmptyTvHint(String icon);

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

  /// View menu: shows or hides the cards' labels. A card's label: the short text under each cover in the library and catalogs (the comic's title, or its series and number; see libraryLabelFocus). Use your language's ordinary word for text under an icon, not 'title'.
  ///
  /// In en, this message translates to:
  /// **'Show Labels'**
  String get libraryShowLabels;

  /// View menu: a checkbox, in the library's grouped view. On, comics that lack the field being grouped by (no series, say) are gathered in one group, named libraryMiscGroup, rather than each standing alone. The app's own name: say what it does.
  ///
  /// In en, this message translates to:
  /// **'Misc Grouping'**
  String get libraryMiscGrouping;

  /// View menu: the folder layout.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get libraryFileMode;

  /// View menu: one grid of all comics.
  ///
  /// In en, this message translates to:
  /// **'All Comics'**
  String get libraryGridMode;

  /// View menu: comics in groups (by series etc.).
  ///
  /// In en, this message translates to:
  /// **'Grouped'**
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

  /// A Label Focus choice (libraryLabelFocus): the label leads with the comic's own title rather than its series.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get libraryTitleLabel;

  /// View menu: which detail a card's label leads with (library; a catalog's view options too, with catalogLabelAsSent), its series (with the issue number) or its own title (a submenu; the choices are librarySeries and libraryTitleLabel). 'Label' as in libraryShowLabels; this name is the app's own, so say what it does rather than translating it word for word.
  ///
  /// In en, this message translates to:
  /// **'Label Focus'**
  String get libraryLabelFocus;

  /// A catalog's Label Focus choice (libraryLabelFocus, in its view options): a book's title as the catalog's server sends it, rather than led by its series and number (librarySeries).
  ///
  /// In en, this message translates to:
  /// **'Server\'s Title'**
  String get catalogLabelAsSent;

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

  /// The empty catalog list in TV mode. {icon} is replaced by the header's Set Up from Another Device button icon (a QR code).
  ///
  /// In en, this message translates to:
  /// **'Add a catalog from a phone or computer using the {icon} button above.'**
  String catalogsEmptyTvHint(String icon);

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
  /// **'Filter and Sort'**
  String get browserFilterSort;

  /// Opens the view options (a menu item and tooltip).
  ///
  /// In en, this message translates to:
  /// **'View Options'**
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

  /// View options: shows or hides the cards' labels. A card's label: the short text under each cover in the library and catalogs (the comic's title, or its series and number; see libraryLabelFocus). Use your language's ordinary word for text under an icon, not 'title'.
  ///
  /// In en, this message translates to:
  /// **'Show labels'**
  String get viewShowLabels;

  /// View options: the trail of pages opened, under the header.
  ///
  /// In en, this message translates to:
  /// **'Show path bar'**
  String get viewShowPathBar;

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

  /// The search page's heading.
  ///
  /// In en, this message translates to:
  /// **'Search Catalog'**
  String get searchPageTitle;

  /// The search box's hint.
  ///
  /// In en, this message translates to:
  /// **'Enter search query...'**
  String get searchHint;

  /// The search button; also the title of the message when a catalog can't be searched.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchButton;

  /// The list of past searches (keep the clock emoji first).
  ///
  /// In en, this message translates to:
  /// **'🕒 History'**
  String get searchHistory;

  /// The list of pinned searches (keep the star emoji first).
  ///
  /// In en, this message translates to:
  /// **'⭐ Favorites'**
  String get searchFavorites;

  /// Empties the list of past searches.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get searchClearHistory;

  /// The catalog offers no search.
  ///
  /// In en, this message translates to:
  /// **'Search is not supported by this catalog.'**
  String get searchUnsupported;

  /// Tooltip: pins a past search to the favorites.
  ///
  /// In en, this message translates to:
  /// **'Pin to favorites'**
  String get searchPin;

  /// Removes an item from a list (a tooltip).
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// The title of the search page's keyboard help sheet.
  ///
  /// In en, this message translates to:
  /// **'Search Dashboard'**
  String get searchHelpTitle;

  /// A heading (in capitals) in the search page's keyboard help.
  ///
  /// In en, this message translates to:
  /// **'SEARCH DASHBOARD'**
  String get searchHelpSection;

  /// Help: what / does.
  ///
  /// In en, this message translates to:
  /// **'Focus search box'**
  String get searchHelpFocus;

  /// Help: what Enter does.
  ///
  /// In en, this message translates to:
  /// **'Perform search with selected'**
  String get searchHelpSearch;

  /// Help: what Down does.
  ///
  /// In en, this message translates to:
  /// **'Move from search box to list'**
  String get searchHelpDown;

  /// Help: what Up does.
  ///
  /// In en, this message translates to:
  /// **'Move from list back to search box'**
  String get searchHelpUp;

  /// Help: what Left / Right do.
  ///
  /// In en, this message translates to:
  /// **'Switch between History and Favorites'**
  String get searchHelpSwitch;

  /// Help: what D does.
  ///
  /// In en, this message translates to:
  /// **'Delete selected item'**
  String get searchHelpDelete;

  /// Help: what P does.
  ///
  /// In en, this message translates to:
  /// **'Pin to favorites (History only)'**
  String get searchHelpPin;

  /// Help: the Down arrow key, as a key name.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get keyDown;

  /// Help: the Up arrow key, as a key name.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get keyUp;

  /// Help: the Left and Right arrow keys, as key names.
  ///
  /// In en, this message translates to:
  /// **'Left / Right'**
  String get keyLeftRight;

  /// A book with no title (its place in the trail of pages).
  ///
  /// In en, this message translates to:
  /// **'Unknown Book'**
  String get detailUnknownBook;

  /// Reads the downloaded copy of a catalog book.
  ///
  /// In en, this message translates to:
  /// **'Read Library Copy'**
  String get detailReadLibraryCopy;

  /// Why a catalog book's buttons are greyed out; notes are reasons joined by " • ".
  ///
  /// In en, this message translates to:
  /// **'Note: {notes}'**
  String detailNote(String notes);

  /// A reason in detailNote: the book can't be read page by page from the server.
  ///
  /// In en, this message translates to:
  /// **'Page streaming not available'**
  String get detailStreamingUnavailable;

  /// The title of a library book's keyboard help sheet.
  ///
  /// In en, this message translates to:
  /// **'Library Details Controls'**
  String get detailHelpTitleLibrary;

  /// The title of a catalog book's keyboard help sheet.
  ///
  /// In en, this message translates to:
  /// **'Comic Details Controls'**
  String get detailHelpTitleCatalog;

  /// A heading (in capitals) in the details page's keyboard help.
  ///
  /// In en, this message translates to:
  /// **'DETAIL CONTROLS'**
  String get detailHelpSection;

  /// Help: what R / Enter do.
  ///
  /// In en, this message translates to:
  /// **'Read this comic'**
  String get detailHelpRead;

  /// Help: what D does.
  ///
  /// In en, this message translates to:
  /// **'Download this comic'**
  String get detailHelpDownload;

  /// Help: what the arrow keys do.
  ///
  /// In en, this message translates to:
  /// **'Scroll details'**
  String get detailHelpScroll;

  /// Help: what Page Up / Page Down / Home / End do.
  ///
  /// In en, this message translates to:
  /// **'Scroll by a page, to the top or the end'**
  String get detailHelpPage;

  /// Help: what Esc does.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get detailHelpBack;

  /// Help: the paging keys, as key names.
  ///
  /// In en, this message translates to:
  /// **'Page Up / Page Down / Home / End'**
  String get keyPaging;

  /// A finished book's progress.
  ///
  /// In en, this message translates to:
  /// **'Finished: {total} pages read'**
  String detailFinished(int total);

  /// A book's reading progress.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total} ({percent}%)'**
  String detailPageOfPercent(int current, int total, int percent);

  /// A book's reading progress (no percentage known).
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String detailPageOf(int current, int total);

  /// An unread book's page count.
  ///
  /// In en, this message translates to:
  /// **'{total} Pages'**
  String detailPages(int total);

  /// Reading progress when the page count is unknown.
  ///
  /// In en, this message translates to:
  /// **'Progress: {percent}%'**
  String detailProgress(int percent);

  /// Shortens the summary.
  ///
  /// In en, this message translates to:
  /// **'Show Less'**
  String get detailShowLess;

  /// Shows the whole summary.
  ///
  /// In en, this message translates to:
  /// **'Show More'**
  String get detailShowMore;

  /// Opens an unread book in the reader.
  ///
  /// In en, this message translates to:
  /// **'Read Now'**
  String get detailReadNow;

  /// Opens a finished book in the reader.
  ///
  /// In en, this message translates to:
  /// **'Read Again'**
  String get detailReadAgain;

  /// Opens a book in the reader where it was left.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get detailResume;

  /// Downloads the book to the library (a button and tooltip).
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get detailDownload;

  /// The details page's title outside a catalog.
  ///
  /// In en, this message translates to:
  /// **'Book Details'**
  String get detailBookDetails;

  /// A ribbon of related books (with no title).
  ///
  /// In en, this message translates to:
  /// **'Related'**
  String get detailRelated;

  /// A download waiting to start.
  ///
  /// In en, this message translates to:
  /// **'Pending...'**
  String get detailPending;

  /// A download under way.
  ///
  /// In en, this message translates to:
  /// **'Downloading...'**
  String get detailDownloading;

  /// The book is downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get detailDownloaded;

  /// A download failed; error is the reason.
  ///
  /// In en, this message translates to:
  /// **'Failed: {error}'**
  String detailFailed(String error);

  /// A download failed for no known reason.
  ///
  /// In en, this message translates to:
  /// **'Unknown error'**
  String get detailUnknownError;

  /// Tries a failed download again.
  ///
  /// In en, this message translates to:
  /// **'Retry Download'**
  String get detailRetryDownload;

  /// A library book's file location (a label).
  ///
  /// In en, this message translates to:
  /// **'File Path'**
  String get detailFilePath;

  /// A label: the book's genres.
  ///
  /// In en, this message translates to:
  /// **'Genre'**
  String get detailGenre;

  /// A label: the book's subjects.
  ///
  /// In en, this message translates to:
  /// **'Subjects'**
  String get detailSubjects;

  /// A label: web links about the book.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get detailLinks;

  /// A label before its value (e.g. "Writer:"); change the colon if the language writes it otherwise.
  ///
  /// In en, this message translates to:
  /// **'{label}:'**
  String labelColon(String label);

  /// A credit's role: writer.
  ///
  /// In en, this message translates to:
  /// **'Writer'**
  String get roleWriter;

  /// A credit's role: author.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get roleAuthor;

  /// A credit's role: artist.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get roleArtist;

  /// A credit's role: penciller.
  ///
  /// In en, this message translates to:
  /// **'Penciller'**
  String get rolePenciller;

  /// A credit's role: inker.
  ///
  /// In en, this message translates to:
  /// **'Inker'**
  String get roleInker;

  /// A credit's role: colorist.
  ///
  /// In en, this message translates to:
  /// **'Colorist'**
  String get roleColorist;

  /// A credit's role: letterer.
  ///
  /// In en, this message translates to:
  /// **'Letterer'**
  String get roleLetterer;

  /// A credit's role: cover artist.
  ///
  /// In en, this message translates to:
  /// **'Cover Artist'**
  String get roleCoverArtist;

  /// A credit's role: editor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get roleEditor;

  /// A credit's role: contributor.
  ///
  /// In en, this message translates to:
  /// **'Contributor'**
  String get roleContributor;

  /// A section's button opening all its items (short: it sits beside the section's title).
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get seeAll;

  /// seeAll with the number of items.
  ///
  /// In en, this message translates to:
  /// **'More ({total})'**
  String seeAllCount(int total);

  /// A file size in bytes.
  ///
  /// In en, this message translates to:
  /// **'{size} B'**
  String sizeBytes(String size);

  /// A file size in kilobytes.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String sizeKB(String size);

  /// A file size in megabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String sizeMB(String size);

  /// A file size in gigabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String sizeGB(String size);

  /// A book's number of pages.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 page} other{{count} pages}}'**
  String pageCount(int count);

  /// Tooltip: opens a web page.
  ///
  /// In en, this message translates to:
  /// **'Open in browser: {url}'**
  String openInBrowser(String url);

  /// Opens a book in the reader (a tooltip).
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get commonRead;

  /// Reader menu (Page Scaling): a checkbox.
  ///
  /// In en, this message translates to:
  /// **'Reset Zoom on Page Turn'**
  String get readerResetZoom;

  /// Reader menu: a checkbox; the page number shows briefly on a turn.
  ///
  /// In en, this message translates to:
  /// **'Show Page Number on Turn'**
  String get readerPageNumber;

  /// Reader menu (touch): how a tap at the edge turns the page.
  ///
  /// In en, this message translates to:
  /// **'Tap Page-Turn'**
  String get readerTapTurn;

  /// Reader menu (touch): how a swipe turns the page.
  ///
  /// In en, this message translates to:
  /// **'Swipe Page-Turn'**
  String get readerSwipeTurn;

  /// Reader menu (touch): how wide the edge areas that turn the page are.
  ///
  /// In en, this message translates to:
  /// **'Tap Zone Width'**
  String get readerTapZone;

  /// A note shown at the book's last page.
  ///
  /// In en, this message translates to:
  /// **'Last page'**
  String get readerLastPage;

  /// A note shown at the book's first page.
  ///
  /// In en, this message translates to:
  /// **'First page'**
  String get readerFirstPage;

  /// Title of the colour picker for the reader's background.
  ///
  /// In en, this message translates to:
  /// **'Select Background Color'**
  String get readerChooseBackground;

  /// A brief note after the O key: the two-page spreads now pair the pages the other way (see readerSwapOffset).
  ///
  /// In en, this message translates to:
  /// **'Two-page offset swapped'**
  String get readerOffsetSwapped;

  /// A brief note after the O key: the two-page spreads are paired the usual way again (see readerSwapOffset).
  ///
  /// In en, this message translates to:
  /// **'Two-page offset reset'**
  String get readerOffsetReset;

  /// Goes back (a button).
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// Shown while a book opens.
  ///
  /// In en, this message translates to:
  /// **'Opening…'**
  String get readerOpening;

  /// Tooltip of the reader's menu button.
  ///
  /// In en, this message translates to:
  /// **'Reader Settings'**
  String get readerSettings;

  /// Reader menu; F11 is the key.
  ///
  /// In en, this message translates to:
  /// **'Enter Full Screen'**
  String get readerEnterFullScreen;

  /// Reader menu; F11 is the key.
  ///
  /// In en, this message translates to:
  /// **'Exit Full Screen'**
  String get readerExitFullScreen;

  /// Reader menu; Esc is the key.
  ///
  /// In en, this message translates to:
  /// **'Exit Reader'**
  String get readerExit;

  /// Reader menu; H is the key.
  ///
  /// In en, this message translates to:
  /// **'Show Help'**
  String get readerShowHelp;

  /// Reader settings: how pages are scaled.
  ///
  /// In en, this message translates to:
  /// **'Page Quality'**
  String get readerPageQuality;

  /// Page quality choice: quick, rougher scaling.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get readerQualityFast;

  /// Page quality choice: smoother scaling.
  ///
  /// In en, this message translates to:
  /// **'Smooth'**
  String get readerQualitySmooth;

  /// Reader settings: how a page fits the screen.
  ///
  /// In en, this message translates to:
  /// **'Page Scaling'**
  String get readerPageScaling;

  /// Page scaling choice.
  ///
  /// In en, this message translates to:
  /// **'Fit to Window'**
  String get readerFitPage;

  /// Page scaling choice.
  ///
  /// In en, this message translates to:
  /// **'Full Width'**
  String get readerFitWidth;

  /// Page scaling choice.
  ///
  /// In en, this message translates to:
  /// **'Full Height'**
  String get readerFitHeight;

  /// Page scaling choice.
  ///
  /// In en, this message translates to:
  /// **'Original Size'**
  String get readerFitOriginal;

  /// Page scaling choice: the zoom set by hand.
  ///
  /// In en, this message translates to:
  /// **'Custom Zoom'**
  String get readerFitCustom;

  /// Reader settings: one or two pages at a time.
  ///
  /// In en, this message translates to:
  /// **'Page Layout'**
  String get readerDisplayMode;

  /// Display mode choice.
  ///
  /// In en, this message translates to:
  /// **'Single Page'**
  String get readerLayoutSingle;

  /// Display mode choice.
  ///
  /// In en, this message translates to:
  /// **'Two-Page Spread'**
  String get readerLayoutSpread;

  /// Display mode choice: two pages when the screen is wide.
  ///
  /// In en, this message translates to:
  /// **'Automatic Layout'**
  String get readerLayoutAuto;

  /// Reader display menu: a checkbox; on, the first page (the cover) stands alone and spreads start with pages 2 and 3.
  ///
  /// In en, this message translates to:
  /// **'First Page Is Cover'**
  String get readerFirstPageCover;

  /// Reader display menu: in two-page spreads, shifts which pages are paired (pages 2+3 instead of 1+2), for books whose spreads come out misaligned; O is its key.
  ///
  /// In en, this message translates to:
  /// **'Swap Two-Page Offset'**
  String get readerSwapOffset;

  /// Reader settings: the reading direction.
  ///
  /// In en, this message translates to:
  /// **'Reading Flow'**
  String get readerReadingFlow;

  /// Reading flow choice (LtR is its short name in the help).
  ///
  /// In en, this message translates to:
  /// **'Left to Right'**
  String get readerLtr;

  /// Reading flow choice, as for manga (RtL is its short name in the help).
  ///
  /// In en, this message translates to:
  /// **'Right to Left'**
  String get readerRtl;

  /// Reading flow choice: pages in one long strip.
  ///
  /// In en, this message translates to:
  /// **'Continuous Vertical'**
  String get readerContinuous;

  /// Page-turn choice: the page slides over.
  ///
  /// In en, this message translates to:
  /// **'Slide'**
  String get readerTurnSlide;

  /// Page-turn choice: the page changes at once.
  ///
  /// In en, this message translates to:
  /// **'Immediate'**
  String get readerTurnImmediate;

  /// Page-turn choice: off.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get readerTurnDisabled;

  /// Reader settings: the colour around the page.
  ///
  /// In en, this message translates to:
  /// **'Background Color'**
  String get readerBackground;

  /// Background choice.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get readerBgBlack;

  /// Background choice.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get readerBgWhite;

  /// Background choice: opens a colour picker.
  ///
  /// In en, this message translates to:
  /// **'Custom Color...'**
  String get readerBgCustom;

  /// Reader background choice. The 'Sampling:' choices colour the space around the page from the page itself; their names are the app's own (from its desktop version), so a short descriptive name is better than a word-for-word one. This one: the typical (median) colour of the page's edges.
  ///
  /// In en, this message translates to:
  /// **'Sampling: Edge Median'**
  String get readerBgMedian;

  /// Reader background choice (see readerBgMedian): the edges' colour, favouring their most vivid parts.
  ///
  /// In en, this message translates to:
  /// **'Sampling: Edge Vibrant'**
  String get readerBgVibrant;

  /// Reader background choice (see readerBgMedian): the edges' commonest colour, made lighter or darker so the page stands out against it like a frame.
  ///
  /// In en, this message translates to:
  /// **'Sampling: Edge Contrast Frame'**
  String get readerBgContrast;

  /// Reader background choice (see readerBgMedian): the edges' average colour, fading gently to the next page's ('temporal': over time, as pages turn).
  ///
  /// In en, this message translates to:
  /// **'Sampling: Edge Temporal Mean'**
  String get readerBgSmooth;

  /// Reader background choice (see readerBgMedian): each side takes its own edge's colour, blending into one another.
  ///
  /// In en, this message translates to:
  /// **'Sampling: Edge 4-Way Gradient'**
  String get readerBgGradient;

  /// Reader background choice (see readerBgMedian): the edges' average colour, ignoring their darkest and brightest bits (stray lines, specks).
  ///
  /// In en, this message translates to:
  /// **'Sampling: Edge Clean Margin'**
  String get readerBgClean;

  /// Reader background choice (see readerBgMedian): one solid colour, the page's dominant vivid hue (its 'vibe', from the whole page, not just the edges).
  ///
  /// In en, this message translates to:
  /// **'Sampling: Vibe Solid'**
  String get readerBgVibe;

  /// Reader background choice (see readerBgVibe): the page's dominant vivid hue, as a gradient.
  ///
  /// In en, this message translates to:
  /// **'Sampling: Vibe Gradient'**
  String get readerBgVibeGradient;

  /// Reader background choice (see readerBgVibe): the page's dominant vivid hue, fading gently to the next page's as pages turn.
  ///
  /// In en, this message translates to:
  /// **'Sampling: Temporal Vibe'**
  String get readerBgTemporalVibe;

  /// Reader image filter: makes old paper that has yellowed look white again, by stretching the page's contrast.
  ///
  /// In en, this message translates to:
  /// **'Auto Contrast (De-Yellow)'**
  String get readerDeYellow;

  /// Tooltip of the reader's back button; also a help line.
  ///
  /// In en, this message translates to:
  /// **'Exit Reader'**
  String get readerExitTooltip;

  /// A page thumbnail not yet loaded: its number on a second line.
  ///
  /// In en, this message translates to:
  /// **'Page\n{page}'**
  String readerPagePlaceholder(int page);

  /// The title of the reader's keyboard help.
  ///
  /// In en, this message translates to:
  /// **'Reader Controls'**
  String get readerHelpTitle;

  /// Reader help heading (capitals).
  ///
  /// In en, this message translates to:
  /// **'NAVIGATION'**
  String get readerHelpNavigation;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Pan or Turn Page (LtR/RtL)'**
  String get readerHelpPanTurn;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Pan or Next / Prev Page'**
  String get readerHelpPanNextPrev;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Step Pan or Next / Prev Page'**
  String get readerHelpStepPan;

  /// Reader help: shows or hides the bars.
  ///
  /// In en, this message translates to:
  /// **'Toggle UI Overlays'**
  String get readerHelpOverlays;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Show Book Information'**
  String get readerHelpInfo;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Show Reader Settings Menu'**
  String get readerHelpMenu;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'First / Last Page'**
  String get readerHelpFirstLast;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Previous / Next Book (Flow sensitive)'**
  String get readerHelpPrevNextBook;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Page-turn (2-finger or mouse drag)'**
  String get readerHelpSwipe;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Toggle Fullscreen'**
  String get readerHelpFullscreen;

  /// Reader help heading (capitals).
  ///
  /// In en, this message translates to:
  /// **'ZOOM & PAN'**
  String get readerHelpZoomPan;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Dynamic Zoom'**
  String get readerHelpDynamicZoom;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Trackpad dynamic zoom'**
  String get readerHelpPinch;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Step Zoom'**
  String get readerHelpStepZoom;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Reset Zoom (Fit Page)'**
  String get readerHelpResetZoom;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Cycle Zoom Levels'**
  String get readerHelpCycleZoom;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Pan when Zoomed In (mouse/2-finger)'**
  String get readerHelpDragPan;

  /// Reader help heading (capitals).
  ///
  /// In en, this message translates to:
  /// **'FLOW & LAYOUT'**
  String get readerHelpFlowLayout;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Cycle Reading Flow (LtR > RtL > Cont)'**
  String get readerHelpCycleFlow;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Cycle Display Mode (Single > Double > Auto)'**
  String get readerHelpCycleDisplay;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Swap Two-Page Offset'**
  String get readerHelpSwapOffset;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Cycle Fit Mode (Fit > Width > Height > 1:1)'**
  String get readerHelpCycleFit;

  /// Reader help heading (capitals), the app's own name for how arrow keys and the space bar move through a zoomed page: they pan across it first and turn the page only at its end.
  ///
  /// In en, this message translates to:
  /// **'SMART SCROLL'**
  String get readerHelpSmartScroll;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Pan in flow direction, then page turn'**
  String get readerHelpFlowPan;

  /// Reader help.
  ///
  /// In en, this message translates to:
  /// **'Pan opposite flow, then page turn'**
  String get readerHelpOppositePan;

  /// Reader help: on reaching a page's edge while panning, the page doesn't turn at once; the next press turns it (the edge acts as a stop, a 'bumper').
  ///
  /// In en, this message translates to:
  /// **'Navigation bumper requires second press'**
  String get readerHelpBumper;

  /// Help: the Left and Right arrow keys.
  ///
  /// In en, this message translates to:
  /// **'Left / Right'**
  String get keyLeftRightArrows;

  /// Help: the Up and Down arrow keys.
  ///
  /// In en, this message translates to:
  /// **'Up / Down'**
  String get keyUpDown;

  /// Help: the Enter key.
  ///
  /// In en, this message translates to:
  /// **'Enter / Return'**
  String get keyEnterReturn;

  /// Help: a swipe or a drag, as an input.
  ///
  /// In en, this message translates to:
  /// **'Swipe / Drag'**
  String get keySwipeDrag;

  /// Help: the mouse wheel with Ctrl.
  ///
  /// In en, this message translates to:
  /// **'Ctrl + Wheel'**
  String get keyCtrlWheel;

  /// Help: a two-finger pinch, as an input.
  ///
  /// In en, this message translates to:
  /// **'Pinch'**
  String get keyPinch;

  /// Help: a double click, as an input.
  ///
  /// In en, this message translates to:
  /// **'Double Click'**
  String get keyDoubleClick;

  /// Help: a drag, as an input.
  ///
  /// In en, this message translates to:
  /// **'Drag'**
  String get keyDrag;

  /// Help: Space, or the mouse wheel down.
  ///
  /// In en, this message translates to:
  /// **'Space / Wheel Dn'**
  String get keySpaceWheelDown;

  /// Help: Shift with Space, or the Up arrow key.
  ///
  /// In en, this message translates to:
  /// **'Shift+Space / Up'**
  String get keyShiftSpaceUp;

  /// Help: reaching the page's edge.
  ///
  /// In en, this message translates to:
  /// **'Page Edge'**
  String get keyPageEdge;

  /// The card for the next book, at the end of one.
  ///
  /// In en, this message translates to:
  /// **'Next Comic'**
  String get readerNextComic;

  /// The card for the previous book, at the start of one.
  ///
  /// In en, this message translates to:
  /// **'Previous Comic'**
  String get readerPreviousComic;

  /// A book card with no cover image.
  ///
  /// In en, this message translates to:
  /// **'No Cover'**
  String get readerNoCover;

  /// The settings screen's title in its top bar; also its help sheet's title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings heading (capitals): the colour theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeMode;

  /// Settings heading (capitals): the interface's size.
  ///
  /// In en, this message translates to:
  /// **'UI Scale'**
  String get settingsUiScale;

  /// Tooltip: a smaller interface; Ctrl + - is the key.
  ///
  /// In en, this message translates to:
  /// **'Smaller (Ctrl + -)'**
  String get settingsSmaller;

  /// Tooltip: a larger interface; Ctrl + + is the key.
  ///
  /// In en, this message translates to:
  /// **'Larger (Ctrl + +)'**
  String get settingsLarger;

  /// Settings heading (capitals): desktop, touch or TV.
  ///
  /// In en, this message translates to:
  /// **'Interface'**
  String get settingsInterfaceMode;

  /// After leaving TV mode: a dialog asking to keep the new interface (it goes back to TV by itself otherwise).
  ///
  /// In en, this message translates to:
  /// **'Keep This Interface?'**
  String get keepModeTitle;

  /// The keep-interface dialog: the countdown before going back to TV mode, in seconds.
  ///
  /// In en, this message translates to:
  /// **'Switching back to TV in {seconds} s.'**
  String keepModeMessage(int seconds);

  /// The keep-interface dialog: go back to TV mode now.
  ///
  /// In en, this message translates to:
  /// **'Switch Back'**
  String get keepModeSwitchBack;

  /// The keep-interface dialog: keep the new interface.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keepModeKeep;

  /// Interface mode choice: picked from the device; mode is the one picked.
  ///
  /// In en, this message translates to:
  /// **'Automatic ({mode})'**
  String settingsModeAutomatic(String mode);

  /// Interface mode: mouse and keyboard.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get modeDesktop;

  /// Interface mode: phones and tablets.
  ///
  /// In en, this message translates to:
  /// **'Touch'**
  String get modeTouch;

  /// Interface mode: a TV with a remote.
  ///
  /// In en, this message translates to:
  /// **'TV'**
  String get modeTv;

  /// Settings heading (capitals): TV mode's click sounds.
  ///
  /// In en, this message translates to:
  /// **'Interface Sounds'**
  String get settingsUiSounds;

  /// Interface sounds level.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get soundOff;

  /// Interface sounds level: too quiet to hear (keeps a sound bar awake).
  ///
  /// In en, this message translates to:
  /// **'Imperceptible'**
  String get soundImperceptible;

  /// Interface sounds level.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get soundQuiet;

  /// Interface sounds level.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get soundNormal;

  /// Settings heading (capitals): where the comics are.
  ///
  /// In en, this message translates to:
  /// **'Library Folder'**
  String get settingsLibraryFolder;

  /// Settings: a switch.
  ///
  /// In en, this message translates to:
  /// **'Allow downloading non-comic formats (e.g. EPUB/MOBI)'**
  String get settingsAllowNonComics;

  /// Settings heading (capitals): developer settings.
  ///
  /// In en, this message translates to:
  /// **'Debug'**
  String get settingsDebug;

  /// Settings (other): a page of advanced settings.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get settingsAdvanced;

  /// Settings (advanced): a switch. On: catalog group headers' menus offer Always Collapse in This Catalog (groupAlwaysCollapse).
  ///
  /// In en, this message translates to:
  /// **'Show \"Always Collapse\" in catalog group menus'**
  String get settingsAlwaysCollapseMenu;

  /// Settings (debug): a switch.
  ///
  /// In en, this message translates to:
  /// **'Show zoom level in reader'**
  String get settingsDebugZoom;

  /// Settings (debug): a switch.
  ///
  /// In en, this message translates to:
  /// **'Show debug bar on catalog pages'**
  String get settingsDebugBar;

  /// Settings (debug): opens the app's log.
  ///
  /// In en, this message translates to:
  /// **'View recent log'**
  String get settingsDebugLog;

  /// Settings (debug): opens a screen showing key presses.
  ///
  /// In en, this message translates to:
  /// **'Input diagnostics…'**
  String get settingsInputDiagnostics;

  /// Settings heading (capitals).
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get settingsMaintenance;

  /// Settings: above the maintenance buttons.
  ///
  /// In en, this message translates to:
  /// **'Perform maintenance tasks to free up space or fix database issues:'**
  String get settingsMaintenanceHint;

  /// Settings: deletes the saved cover images.
  ///
  /// In en, this message translates to:
  /// **'Clear Image Cache'**
  String get settingsClearImageCache;

  /// Said after settingsClearImageCache.
  ///
  /// In en, this message translates to:
  /// **'Image cache cleared!'**
  String get settingsImageCacheCleared;

  /// Settings: forgets the saved catalog pages.
  ///
  /// In en, this message translates to:
  /// **'Clear Data Cache'**
  String get settingsClearDataCache;

  /// Said after settingsClearDataCache.
  ///
  /// In en, this message translates to:
  /// **'Data cache cleared!'**
  String get settingsDataCacheCleared;

  /// Settings: empties the library's database (a button and its dialog's title).
  ///
  /// In en, this message translates to:
  /// **'Wipe Library DB'**
  String get settingsWipeLibrary;

  /// Asks before settingsWipeLibrary.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to reset the local library database?\n\nWARNING: This will permanently wipe all reading progress for local comics. The database will be rebuilt automatically next time you visit the Library.'**
  String get settingsWipeLibraryMessage;

  /// Confirms settingsWipeLibrary.
  ///
  /// In en, this message translates to:
  /// **'Wipe'**
  String get settingsWipe;

  /// Said after settingsWipeLibrary.
  ///
  /// In en, this message translates to:
  /// **'Local library database has been cleared.'**
  String get settingsLibraryWiped;

  /// Settings heading (capitals): the app's name and version.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// The app's one-line description.
  ///
  /// In en, this message translates to:
  /// **'A comic browser/streamer/downloader/reader for OPDS catalogs'**
  String get settingsAppDescription;

  /// A link to the app's web page.
  ///
  /// In en, this message translates to:
  /// **'Project Home on GitHub'**
  String get settingsProjectHome;

  /// Settings > About: opens the list of the open-source software in the app and its licences.
  ///
  /// In en, this message translates to:
  /// **'Open-Source Licences'**
  String get settingsLicenses;

  /// A colour theme.
  ///
  /// In en, this message translates to:
  /// **'Classic Light'**
  String get themeLight;

  /// A colour theme.
  ///
  /// In en, this message translates to:
  /// **'Classic Dark'**
  String get themeDark;

  /// A colour theme: pure black, for OLED screens.
  ///
  /// In en, this message translates to:
  /// **'Black'**
  String get themeOled;

  /// A colour theme.
  ///
  /// In en, this message translates to:
  /// **'Blue Dark'**
  String get themeBlue;

  /// A colour theme.
  ///
  /// In en, this message translates to:
  /// **'Blue Light'**
  String get themeLightBlue;

  /// Chooses another library folder.
  ///
  /// In en, this message translates to:
  /// **'Change Folder...'**
  String get folderChange;

  /// Tooltip of the info button beside the library folder (iPhone, iPad).
  ///
  /// In en, this message translates to:
  /// **'Where is it?'**
  String get folderWhere;

  /// iPhone/iPad: the start of the sentence before the folder's location.
  ///
  /// In en, this message translates to:
  /// **'The library is in the Files app, under'**
  String get folderFilesBefore;

  /// iPhone/iPad: the library's place in the Files app; use the Files app's own name for "On My iPad" in the language.
  ///
  /// In en, this message translates to:
  /// **'On My iPad (or iPhone) › ComicCatcher'**
  String get folderFilesLocation;

  /// iPhone/iPad: after the folder's location.
  ///
  /// In en, this message translates to:
  /// **'Comics you download are saved there, and you can also copy your own in with the Files app.'**
  String get folderFilesAfter;

  /// Closes a message.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// Saves (a tooltip).
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Said when the library folder changes.
  ///
  /// In en, this message translates to:
  /// **'Library folder updated to: {name}'**
  String folderUpdated(String name);

  /// Chooses a library folder (the empty library, while comics are in the app's own storage).
  ///
  /// In en, this message translates to:
  /// **'Choose Folder...'**
  String get folderChoose;

  /// Under folderChoose.
  ///
  /// In en, this message translates to:
  /// **'The library is in the app\'s private storage, which other apps can\'t reach. Choose a folder to read your comics from; downloads will go there too.'**
  String get folderChooseHint;

  /// Title of the dialog when the library leaves the app's own storage.
  ///
  /// In en, this message translates to:
  /// **'Comics in App Storage'**
  String get storageTitle;

  /// A number of comics and their total size.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 comic} other{{count} comics}} ({size})'**
  String storageComics(int count, String size);

  /// Asks what to do with the comics; comics is storageComics, folder the new library folder.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{comics} is in the app\'s private storage, which other apps can\'t reach and which is deleted when the app is uninstalled.\n\nMove it to {folder}?} other{{comics} are in the app\'s private storage, which other apps can\'t reach and which is deleted when the app is uninstalled.\n\nMove them to {folder}?}}'**
  String storageMessage(int count, String comics, String folder);

  /// Moves the comics to the new folder.
  ///
  /// In en, this message translates to:
  /// **'Move'**
  String get storageMove;

  /// Leaves the comics where they are.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get storageLeave;

  /// Progress while moving comics.
  ///
  /// In en, this message translates to:
  /// **'Moving {done} of {total}...'**
  String storageMoving(int done, int total);

  /// Progress while deleting comics.
  ///
  /// In en, this message translates to:
  /// **'Deleting...'**
  String get storageDeleting;

  /// Said after moving; comics is storageComics.
  ///
  /// In en, this message translates to:
  /// **'Moved {comics} to {folder}'**
  String storageMoved(String comics, String folder);

  /// Said after deleting; comics is storageComics.
  ///
  /// In en, this message translates to:
  /// **'Deleted {comics}'**
  String storageDeleted(String comics);

  /// Moving or deleting failed part way.
  ///
  /// In en, this message translates to:
  /// **'Stopped after {done} of {total}: {error}'**
  String storageStopped(int done, int total, String error);

  /// Settings: comics still in the app's own storage.
  ///
  /// In en, this message translates to:
  /// **'Comics left in app storage: {count} ({size})'**
  String storageLeft(int count, String size);

  /// Settings: asks what to do with storageLeft's comics.
  ///
  /// In en, this message translates to:
  /// **'Move or Delete...'**
  String get storageMoveOrDelete;

  /// The colour picker's default title.
  ///
  /// In en, this message translates to:
  /// **'Select Color'**
  String get colorSelect;

  /// The colour picker's text field for a hex colour code (#rrggbb).
  ///
  /// In en, this message translates to:
  /// **'Hex'**
  String get colorHex;

  /// The downloads panel's title, and its header button's tooltip.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get downloadsTitle;

  /// Removes finished downloads from the list.
  ///
  /// In en, this message translates to:
  /// **'Clear Completed'**
  String get downloadsClearCompleted;

  /// The downloads list is empty.
  ///
  /// In en, this message translates to:
  /// **'No active downloads'**
  String get downloadsNone;

  /// Tooltip: stops a download.
  ///
  /// In en, this message translates to:
  /// **'Cancel Download'**
  String get downloadsCancel;

  /// Tooltip: removes a finished download from the list.
  ///
  /// In en, this message translates to:
  /// **'Remove from list'**
  String get downloadsRemove;

  /// TV: the screen that lets a phone add catalogs (its title, and the button's tooltip).
  ///
  /// In en, this message translates to:
  /// **'Set Up from Another Device'**
  String get tvSetupTitle;

  /// TV setup: above the QR code and address.
  ///
  /// In en, this message translates to:
  /// **'On a phone or computer on the same network, scan the code or open:'**
  String get tvSetupHowTo;

  /// TV setup: no network to serve the page on.
  ///
  /// In en, this message translates to:
  /// **'This device isn\'t on a network.'**
  String get tvSetupNoNetwork;

  /// TV setup: while the page's server starts.
  ///
  /// In en, this message translates to:
  /// **'Starting…'**
  String get tvSetupStarting;

  /// TV setup: accepts a change sent from the phone.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get tvSetupAccept;

  /// TV setup: rejects a change sent from the phone.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get tvSetupReject;

  /// TV setup: asks before adding a catalog sent from the phone.
  ///
  /// In en, this message translates to:
  /// **'Add the catalog \"{name}\" ({url})?'**
  String tvSetupAdd(String name, String url);

  /// TV setup: asks before saving a catalog's changes.
  ///
  /// In en, this message translates to:
  /// **'Save the changes to \"{name}\"?'**
  String tvSetupSave(String name);

  /// TV setup: asks before saving a catalog's changes, its name changed.
  ///
  /// In en, this message translates to:
  /// **'Save the changes to \"{name}\" (renamed \"{newName}\")?'**
  String tvSetupSaveRenamed(String name, String newName);

  /// TV setup: asks before deleting a catalog.
  ///
  /// In en, this message translates to:
  /// **'Delete the catalog \"{name}\"?'**
  String tvSetupDelete(String name);

  /// Connection test result (capitals): the catalog answered.
  ///
  /// In en, this message translates to:
  /// **'SUCCESS'**
  String get connectionSuccess;

  /// Connection test result (capitals): it didn't.
  ///
  /// In en, this message translates to:
  /// **'CONNECTION FAILED'**
  String get connectionFailed;

  /// Tooltip of a header's menu button (more actions).
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get headerMore;

  /// The keyboard help sheet's title when a screen names none.
  ///
  /// In en, this message translates to:
  /// **'Controls'**
  String get helpDefaultTitle;

  /// Keyboard help heading (capitals): keys that work everywhere.
  ///
  /// In en, this message translates to:
  /// **'GLOBAL NAVIGATION'**
  String get helpGlobalNavigation;

  /// Help: what Ctrl + F does.
  ///
  /// In en, this message translates to:
  /// **'Jump to Catalogs list'**
  String get helpJumpCatalogs;

  /// Help: what Ctrl + L does.
  ///
  /// In en, this message translates to:
  /// **'Jump to Library'**
  String get helpJumpLibrary;

  /// Help: what Ctrl + +/- do.
  ///
  /// In en, this message translates to:
  /// **'Adjust UI scaling'**
  String get helpAdjustScale;

  /// Help: what Ctrl + 0 does.
  ///
  /// In en, this message translates to:
  /// **'Reset UI scaling'**
  String get helpResetScale;

  /// Help: what F11 / F do.
  ///
  /// In en, this message translates to:
  /// **'Toggle fullscreen'**
  String get helpFullscreen;

  /// Help: what F5 does.
  ///
  /// In en, this message translates to:
  /// **'Refresh the current view'**
  String get helpRefresh;

  /// Help: what Ctrl + Q does.
  ///
  /// In en, this message translates to:
  /// **'Quit application'**
  String get helpQuit;

  /// Keyboard help heading (capitals).
  ///
  /// In en, this message translates to:
  /// **'HELP'**
  String get helpHelp;

  /// Help: what H / Ctrl + H do.
  ///
  /// In en, this message translates to:
  /// **'Toggle this help popover'**
  String get helpToggle;

  /// At the foot of the keyboard help.
  ///
  /// In en, this message translates to:
  /// **'Click anywhere or press any key to close'**
  String get helpClose;

  /// Keyboard help heading (capitals): moving between cards with the keys.
  ///
  /// In en, this message translates to:
  /// **'KEYBOARD CURSOR'**
  String get helpKeyboardCursor;

  /// Help: what Ctrl + arrow keys do.
  ///
  /// In en, this message translates to:
  /// **'Enter cursor mode and move across visible cards'**
  String get helpCursorMove;

  /// Help: what Enter does on a card.
  ///
  /// In en, this message translates to:
  /// **'Open focused card'**
  String get helpCursorOpen;

  /// Help: what the Menu key does on a card.
  ///
  /// In en, this message translates to:
  /// **'Open focused card menu'**
  String get helpCursorMenu;

  /// Help: what Space does on a card.
  ///
  /// In en, this message translates to:
  /// **'Toggle bulk-selection on focused card'**
  String get helpCursorSelect;

  /// Help: what Esc, the mouse or another key do.
  ///
  /// In en, this message translates to:
  /// **'Exit cursor mode'**
  String get helpCursorExit;

  /// Keyboard help heading (capitals).
  ///
  /// In en, this message translates to:
  /// **'VIEW CONTROLS'**
  String get helpViewControls;

  /// Help: what T does, showing or hiding the cards' labels. A card's label: the short text under each cover in the library and catalogs (the comic's title, or its series and number; see libraryLabelFocus). Use your language's ordinary word for text under an icon, not 'title'.
  ///
  /// In en, this message translates to:
  /// **'Toggle item labels'**
  String get helpToggleLabels;

  /// Help: what Z / Shift+Z do.
  ///
  /// In en, this message translates to:
  /// **'Larger / smaller cards'**
  String get helpCardSize;

  /// Help: what S does.
  ///
  /// In en, this message translates to:
  /// **'Toggle bulk-selection mode'**
  String get helpSelectMode;

  /// Help: what \ does.
  ///
  /// In en, this message translates to:
  /// **'Toggle all sections (expand/collapse)'**
  String get helpToggleSections;

  /// Help: what [ does.
  ///
  /// In en, this message translates to:
  /// **'Toggle active section'**
  String get helpToggleSection;

  /// Help: what ] does.
  ///
  /// In en, this message translates to:
  /// **'Follow section link (e.g. See All)'**
  String get helpFollowLink;

  /// Help: Ctrl with the arrow keys.
  ///
  /// In en, this message translates to:
  /// **'Ctrl + Arrows'**
  String get keyCtrlArrows;

  /// Help: the Menu key, or Shift with F10.
  ///
  /// In en, this message translates to:
  /// **'Menu / Shift+F10'**
  String get keyMenu;

  /// Help: the space bar.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get keySpace;

  /// Help: Esc, the mouse, or any other key.
  ///
  /// In en, this message translates to:
  /// **'Esc / Mouse / Other key'**
  String get keyEscMouseOther;

  /// Screen reader: a card still loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get cardLoading;

  /// Closes the connection test's result.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get connectionGotIt;

  /// Said when a book starts downloading.
  ///
  /// In en, this message translates to:
  /// **'Started download of \"{title}\"'**
  String downloadStarted(String title);

  /// The library group of comics that fit no other group (e.g. no series).
  ///
  /// In en, this message translates to:
  /// **'Miscellaneous'**
  String get libraryMiscGroup;

  /// The Miscellaneous group's header, with how many comics it holds.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} Miscellaneous}}'**
  String libraryMiscGroupCount(int count);

  /// The setup page's name for the TV app; device is the TV's name.
  ///
  /// In en, this message translates to:
  /// **'ComicCatcher on {device}'**
  String setupPageApp(String device);

  /// Setup page (on a phone): the list of catalogs' heading.
  ///
  /// In en, this message translates to:
  /// **'Catalogs'**
  String get setupPageCatalogs;

  /// Setup page: the catalog list is empty.
  ///
  /// In en, this message translates to:
  /// **'None yet.'**
  String get setupPageNone;

  /// Setup page: a button, and the add form's heading.
  ///
  /// In en, this message translates to:
  /// **'Add a catalog'**
  String get setupPageAdd;

  /// Setup page: under the list; app is setupPageApp or ComicCatcher.
  ///
  /// In en, this message translates to:
  /// **'{app} asks before any change is made.'**
  String setupPageAsksChange(String app);

  /// Setup page: the edit form's heading.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String setupPageEditTitle(String name);

  /// Setup page: a field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get setupPageName;

  /// Setup page: a field, the catalog's web address.
  ///
  /// In en, this message translates to:
  /// **'Address (URL)'**
  String get setupPageAddress;

  /// Setup page: the sign-in method (a choice).
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get setupPageMethod;

  /// Setup page: sign-in choice.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get setupPageAuthNone;

  /// Setup page: sign-in choice.
  ///
  /// In en, this message translates to:
  /// **'Username and password'**
  String get setupPageAuthBasic;

  /// Setup page: sign-in choice, and its field: an access token.
  ///
  /// In en, this message translates to:
  /// **'Token'**
  String get setupPageAuthToken;

  /// Setup page: sign-in choice, and its field.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get setupPageAuthApiKey;

  /// Setup page: a field.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get setupPageUsername;

  /// Setup page: a field.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get setupPagePassword;

  /// Setup page: shown in an empty secret field when editing; left empty, the saved one is kept.
  ///
  /// In en, this message translates to:
  /// **'(unchanged)'**
  String get setupPageUnchanged;

  /// Setup page: a switch.
  ///
  /// In en, this message translates to:
  /// **'Check the server\'s certificate'**
  String get setupPageVerify;

  /// Setup page: a switch.
  ///
  /// In en, this message translates to:
  /// **'Skip the book details screen'**
  String get setupPageSkip;

  /// Setup page: how long lists are shown (a choice).
  ///
  /// In en, this message translates to:
  /// **'Paging'**
  String get setupPagePaging;

  /// Setup page: paging choice.
  ///
  /// In en, this message translates to:
  /// **'Scrolled'**
  String get setupPageScrolled;

  /// Setup page: paging choice.
  ///
  /// In en, this message translates to:
  /// **'Paged'**
  String get setupPagePaged;

  /// Setup page: a field of extra HTTP headers.
  ///
  /// In en, this message translates to:
  /// **'Custom headers (one \"Name: value\" a line)'**
  String get setupPageHeaders;

  /// Setup page: sends the form to the TV.
  ///
  /// In en, this message translates to:
  /// **'Send to ComicCatcher'**
  String get setupPageSend;

  /// Setup page: under the form; app is setupPageApp or ComicCatcher.
  ///
  /// In en, this message translates to:
  /// **'{app} asks before saving.'**
  String setupPageAsksSave(String app);

  /// Setup page: a link.
  ///
  /// In en, this message translates to:
  /// **'Back to the list'**
  String get setupPageBack;

  /// Setup page: the result's heading when the change was made.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get setupPageDone;

  /// Setup page: the result's heading when it wasn't.
  ///
  /// In en, this message translates to:
  /// **'Not done'**
  String get setupPageNotDone;

  /// Setup page: the form was sent without them.
  ///
  /// In en, this message translates to:
  /// **'A catalog needs a name and an address.'**
  String get setupPageNeedsNameUrl;

  /// Setup page: the TV rejected the change.
  ///
  /// In en, this message translates to:
  /// **'Not saved: the change was declined in {app}.'**
  String setupPageDeclined(String app);

  /// Setup page: the catalog was saved.
  ///
  /// In en, this message translates to:
  /// **'Saved: \"{name}\".'**
  String setupPageSaved(String name);

  /// Setup page: the catalog was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted: \"{name}\".'**
  String setupPageDeleted(String name);

  /// A catalog page's title when the server gives none.
  ///
  /// In en, this message translates to:
  /// **'Feed'**
  String get feedFallbackPage;

  /// A catalog page's section of links to other pages, when the server gives it no title.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get feedFallbackBrowse;

  /// A catalog page's section of books, when the server gives it no title.
  ///
  /// In en, this message translates to:
  /// **'Publications'**
  String get feedFallbackPublications;

  /// A section of a catalog page, when the server gives it no title.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get feedFallbackGroup;

  /// A link to the page above, in the path bar, when the server gives it no title.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get feedFallbackUp;

  /// A link to another catalog page, when the server gives it no title.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get feedFallbackUntitled;

  /// A book's title when the server gives none.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get feedFallbackUnknown;

  /// Library group (grouped by series): comics with no series.
  ///
  /// In en, this message translates to:
  /// **'Standalone'**
  String get libraryNoSeries;

  /// Library group (grouped by publisher): comics with no publisher.
  ///
  /// In en, this message translates to:
  /// **'Unknown Publisher'**
  String get libraryUnknownPublisher;

  /// Library group (grouped by writer): comics with no writer.
  ///
  /// In en, this message translates to:
  /// **'Unknown Writer'**
  String get libraryUnknownWriter;

  /// Library group (grouped by artist): comics with no artist.
  ///
  /// In en, this message translates to:
  /// **'Unknown Artist'**
  String get libraryUnknownArtist;

  /// A comic's card label when it has neither a series nor a title.
  ///
  /// In en, this message translates to:
  /// **'Unknown Comic'**
  String get libraryUnknownComic;

  /// Library scan progress: the scan has just begun.
  ///
  /// In en, this message translates to:
  /// **'Starting scan...'**
  String get libraryScanStarting;

  /// Library scan progress: listing the library folder's comic files.
  ///
  /// In en, this message translates to:
  /// **'Discovering files...'**
  String get libraryScanDiscovering;

  /// Library scan progress: comics read so far, of the files found.
  ///
  /// In en, this message translates to:
  /// **'Updated {current}/{total}...'**
  String libraryScanUpdated(int current, int total);

  /// About section: the build's source revision (a short code like e53dee3); its build date may follow.
  ///
  /// In en, this message translates to:
  /// **'Build {commit}'**
  String settingsBuild(String commit);

  /// About section: a build made without its revision recorded (by a developer).
  ///
  /// In en, this message translates to:
  /// **'Development build'**
  String get settingsDevelopmentBuild;

  /// Test Connection result: the catalog answered; url is its address, status the HTTP status (200).
  ///
  /// In en, this message translates to:
  /// **'Connected successfully to {url}.\nStatus Code: {status}'**
  String connectionConnected(String url, int status);

  /// Test Connection result: the server answered with an HTTP error status (401, 404...).
  ///
  /// In en, this message translates to:
  /// **'Server returned status {status}'**
  String connectionStatus(int status);

  /// Test Connection result: no answer; detail is the system's own error text (often English).
  ///
  /// In en, this message translates to:
  /// **'Error: {detail}'**
  String connectionError(String detail);

  /// Test Connection result, after connectionStatus: why it failed. Cloudflare is a web service's name; a browser check is its 'are you human' page.
  ///
  /// In en, this message translates to:
  /// **'This server is protected by a Cloudflare browser check that OPDS apps can\'t pass.'**
  String get connectionCloudflare;

  /// The library folder's name when it's the app's own private folder (Android, desktop), which other apps can't reach.
  ///
  /// In en, this message translates to:
  /// **'App storage (private)'**
  String get storageAppPrivate;

  /// iOS: the library folder's name when it's the app's own folder, which the Files app shows.
  ///
  /// In en, this message translates to:
  /// **'App storage (in Files)'**
  String get storageAppInFiles;

  /// Library top bar, after the title in smaller text: the current view. Every comic in one grid.
  ///
  /// In en, this message translates to:
  /// **'All Comics'**
  String get libraryViewGrid;

  /// Library top bar, after the title in smaller text: the current view. Comics in a section per series.
  ///
  /// In en, this message translates to:
  /// **'Grouped by Series'**
  String get libraryViewBySeries;

  /// Library top bar, after the title in smaller text: the current view. Comics in a section per publisher.
  ///
  /// In en, this message translates to:
  /// **'Grouped by Publisher'**
  String get libraryViewByPublisher;

  /// Library top bar, after the title in smaller text: the current view. Comics in a section per writer.
  ///
  /// In en, this message translates to:
  /// **'Grouped by Writer'**
  String get libraryViewByWriter;

  /// Library top bar, after the title in smaller text: the current view. Comics in a section per artist.
  ///
  /// In en, this message translates to:
  /// **'Grouped by Artist'**
  String get libraryViewByArtist;

  /// Library top bar, after the title in smaller text: the current view. The library's folders and files (the View menu's File Mode).
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get libraryViewFiles;

  /// Reader settings: the heading over reading flow, display mode and page scaling.
  ///
  /// In en, this message translates to:
  /// **'Reading'**
  String get readerSectionReading;

  /// Reader settings: the heading over the background, image filters and page quality.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get readerSectionAppearance;

  /// Reader settings: the heading over how pages turn (taps, swipes, zoom reset, page number).
  ///
  /// In en, this message translates to:
  /// **'Page Turning'**
  String get readerSectionPageTurning;

  /// View options: the heading over settings for browsing in general (the path bar).
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get viewSectionGeneral;

  /// View options: the heading over the cards' settings (labels, size), shared with the library.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get viewSectionCards;

  /// View options: the heading over settings saved for the open catalog only (its display).
  ///
  /// In en, this message translates to:
  /// **'This catalog'**
  String get viewSectionCatalog;

  /// Library view preferences: the heading over the view mode and grouping.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get librarySectionView;

  /// Library view preferences: the heading over the sort order and direction.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get librarySectionSort;

  /// Settings: the heading over the theme, UI scale, interface mode and sounds.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// Settings: the heading over the library folder and what it scans.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsSectionLibrary;

  /// Settings > Appearance: a switch, the launch animation.
  ///
  /// In en, this message translates to:
  /// **'Startup Animation'**
  String get settingsStartupAnimation;

  /// Settings > Appearance: the app's language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// Settings > Language: the device's language.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get settingsLanguageAutomatic;

  /// Settings: the heading over Debug and About.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get settingsSectionOther;

  /// Settings > Maintenance: the space the app uses, and free space.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get settingsStorage;

  /// Settings > Storage: the app's total; size is formatted, as 1.2 GB.
  ///
  /// In en, this message translates to:
  /// **'Used by the app: {size}'**
  String storageUsedByApp(String size);

  /// Settings > Storage: cover thumbnails kept (library and catalogs).
  ///
  /// In en, this message translates to:
  /// **'Thumbnails {size}'**
  String storageCovers(String size);

  /// Settings > Storage: the library's database.
  ///
  /// In en, this message translates to:
  /// **'Database {size}'**
  String storageDatabase(String size);

  /// Settings > Storage: the log and catalog icons.
  ///
  /// In en, this message translates to:
  /// **'Log and icons {size}'**
  String storageOther(String size);

  /// Settings > Storage: comics in the app's own storage.
  ///
  /// In en, this message translates to:
  /// **'Comics {size}'**
  String storageLibrary(String size);

  /// Settings > Storage (iOS): deleted comics still in the Files app's Recently Deleted for the app's folder, taking space until emptied there. Use the Files app's own names.
  ///
  /// In en, this message translates to:
  /// **'Recently Deleted (in Files) {size}'**
  String storageRecentlyDeleted(String size);

  /// Settings > Storage: a partition's free space and size.
  ///
  /// In en, this message translates to:
  /// **'{free} free of {total}'**
  String storageFreeOf(String free, String total);

  /// A theme in a project's dark look; server is its name (CoCa, Komga, Stump).
  ///
  /// In en, this message translates to:
  /// **'{server} Dark'**
  String themeServerDark(String server);

  /// A theme in a project's light look; server is its name (CoCa, Komga, Stump).
  ///
  /// In en, this message translates to:
  /// **'{server} Light'**
  String themeServerLight(String server);

  /// Settings > Library Folder: the files in it (comics or not) and their size; size is formatted, as 56 GB.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 file} other{{count} files}} · {size}'**
  String libraryFolderUsage(int count, String size);

  /// The reader menu's entry that starts clip mode: drag a box over the page to share that part.
  ///
  /// In en, this message translates to:
  /// **'Clip & Share'**
  String get readerClip;

  /// Clip mode: the hint shown until a box is drawn.
  ///
  /// In en, this message translates to:
  /// **'Drag to draw a box'**
  String get readerClipHint;

  /// Clip mode: the button that clips the box's part of the page.
  ///
  /// In en, this message translates to:
  /// **'Clip'**
  String get readerClipConfirm;

  /// Clip mode's result: the clipped image's size in pixels.
  ///
  /// In en, this message translates to:
  /// **'{width} × {height} pixels'**
  String readerClipSize(int width, int height);

  /// Clip mode's result (desktop): the button opening the system's share dialog.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get readerClipShare;

  /// Clip mode's result (Linux): the button putting the image on the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get readerClipCopy;

  /// Clip mode's result (desktop): the button saving the image to a file.
  ///
  /// In en, this message translates to:
  /// **'Save As…'**
  String get readerClipSave;

  /// Clip mode's result: said once the image is on the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to the clipboard'**
  String get readerClipCopied;

  /// Clip mode's result: said when the image couldn't be put on the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t copy the image'**
  String get readerClipCopyFailed;

  /// Clip mode's result: said once the image is saved, with the file's path.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String readerClipSaved(String path);

  /// Settings > Startup: where the app starts (the last visited section, the library, the catalog list or one catalog).
  ///
  /// In en, this message translates to:
  /// **'Startup Screen'**
  String get settingsStartScreen;

  /// Settings > Startup Screen: start where the app was left (the section, and the catalog open then).
  ///
  /// In en, this message translates to:
  /// **'Last Visited'**
  String get settingsStartLastVisited;

  /// Settings > Startup Screen: start on the list of catalogs (each catalog is offered too, by its name).
  ///
  /// In en, this message translates to:
  /// **'Catalog List'**
  String get settingsStartCatalogList;

  /// Settings: the heading over what happens when the app starts (the startup screen, the animation).
  ///
  /// In en, this message translates to:
  /// **'Startup'**
  String get settingsSectionStartup;

  /// A button on the empty catalog list: bring over the catalogs of the earlier (Python) ComicCatcher app.
  ///
  /// In en, this message translates to:
  /// **'Import catalogs from ComicCatcher 0.7'**
  String get catalogsImportOffer;

  /// Title of the dialog importing the earlier ComicCatcher app's catalogs.
  ///
  /// In en, this message translates to:
  /// **'Import from ComicCatcher 0.7'**
  String get catalogsImportTitle;

  /// What the import brings: the number of catalogs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 catalog} other{{count} catalogs}}, with their sign-ins and searches.'**
  String catalogsImportCount(int count);

  /// After importing the earlier ComicCatcher app's catalogs: also use its library folder (its path shown below)?
  ///
  /// In en, this message translates to:
  /// **'Use its library folder?'**
  String get catalogsImportLibrary;

  /// The import dialog's button that imports.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get catalogsImportAction;

  /// Title of the web page (served by the app to a phone or computer) for sending comic files to the app's library.
  ///
  /// In en, this message translates to:
  /// **'Add Comics'**
  String get uploadPageTitle;

  /// Upload page: the label of the file chooser.
  ///
  /// In en, this message translates to:
  /// **'Comic files (CBZ, CBR, CB7, CBT or PDF)'**
  String get uploadPageChoose;

  /// Upload page: the button sending the chosen files.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get uploadPageSend;

  /// Upload page: a chosen file's state before it is sent.
  ///
  /// In en, this message translates to:
  /// **'Waiting…'**
  String get uploadPageWaiting;

  /// Upload page: a file was added; name is its file name in the library.
  ///
  /// In en, this message translates to:
  /// **'Added to the library as {name}'**
  String uploadPageAdded(String name);

  /// Upload page: a file refused, as not a comic; name is its file name.
  ///
  /// In en, this message translates to:
  /// **'{name} isn\'t a comic file (CBZ, CBR, CB7, CBT or PDF).'**
  String uploadPageNotComic(String name);

  /// Upload page: a file could not be sent.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send it.'**
  String get uploadPageFailed;

  /// Upload page: under the form; app is setupPageApp or ComicCatcher.
  ///
  /// In en, this message translates to:
  /// **'The files go straight into the library of {app}, while its screen for this is open.'**
  String uploadPageNote(String app);

  /// TV: the screen (and the library header's button) serving the upload page to another device.
  ///
  /// In en, this message translates to:
  /// **'Add Comics from Another Device'**
  String get tvUploadTitle;

  /// TV upload screen: under the address.
  ///
  /// In en, this message translates to:
  /// **'Comic files sent from that page are added to the library while this screen is open.'**
  String get tvUploadAbout;

  /// TV upload screen: heading of the list of files received.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get tvUploadAdded;

  /// TV screens serving a page to another device (catalog setup, adding comics): the switch serving it over HTTPS (with the app's own certificate).
  ///
  /// In en, this message translates to:
  /// **'Use Encrypted Connection'**
  String get tvPageHttps;

  /// TV page screens: under the address, with HTTPS off.
  ///
  /// In en, this message translates to:
  /// **'No encryption. Data sent using that page will cross your home network unencrypted.'**
  String get tvPageUnencrypted;

  /// TV page screens: under the address, with HTTPS on; the browser's warning about a self-signed certificate is expected.
  ///
  /// In en, this message translates to:
  /// **'Encryption enabled. The first time a browser goes to that page, it will warn about this device. Choose to continue (often under Advanced).'**
  String get tvPageEncrypted;

  /// A book's quick details, the book selected with others: its bulk actions (Download; Mark Read, Mark Unread, Delete) act on them all. Always 2 or more.
  ///
  /// In en, this message translates to:
  /// **'Applies to the {count} selected'**
  String popoverAppliesToSelected(int count);

  /// A catalog that answers with an OPDS 2 (JSON) feed: the OPDS badge's tooltip on the catalog list, and the connection test's result.
  ///
  /// In en, this message translates to:
  /// **'OPDS 2.0 catalog'**
  String get catalogKindOpds2;

  /// A catalog that answers with an OPDS 1.2 (Atom) feed: the OPDS badge's tooltip on the catalog list, and the connection test's result.
  ///
  /// In en, this message translates to:
  /// **'OPDS 1.2 catalog'**
  String get catalogKindOpds12;

  /// Under a greyed-out setting (Label Focus) on an OPDS 1.2 catalog: it only works with OPDS 2.
  ///
  /// In en, this message translates to:
  /// **'Needs an OPDS 2.0 catalog'**
  String get catalogNeedsOpds2;

  /// View Options > This catalog: how the catalog's sections are laid out (cards, mixed, lists).
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get viewLayout;

  /// Layout choice: every section as cards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get viewLayoutCards;

  /// Layout choice: navigation as lists, books as cards (the default).
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get viewLayoutMixed;

  /// Layout choice: every section as lists, books as rows too.
  ///
  /// In en, this message translates to:
  /// **'Lists'**
  String get viewLayoutLists;

  /// Under the Mixed layout choice: what it does.
  ///
  /// In en, this message translates to:
  /// **'Lists for navigation, cards for books'**
  String get viewLayoutMixedDetail;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'pt',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
