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
