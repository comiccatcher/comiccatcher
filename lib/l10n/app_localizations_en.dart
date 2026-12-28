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
}
