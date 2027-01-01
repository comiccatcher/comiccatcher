import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'app_data.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

/// Now, as last_read holds it: seconds since the epoch (Python
/// time.time()).
double _nowSeconds() => DateTime.now().millisecondsSinceEpoch / Duration.millisecondsPerSecond;

/// An empty list, as a JSON column holds it.
const String kEmptyJsonList = '[]';

/// An empty JSON object, the default custom headers.
const String kEmptyJsonObject = '{}';

/// Python mark_as_read's page for a comic whose page count is not known.
const int kUnknownPageCount = 9999;

class Comics extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get filePath => text().unique()();
  RealColumn get fileMtime => real()();
  TextColumn get title => text().nullable()();
  TextColumn get series => text().nullable()();
  TextColumn get issue => text().nullable()();
  TextColumn get volume => text().nullable()();
  TextColumn get year => text().nullable()();
  TextColumn get month => text().nullable()();
  TextColumn get publisher => text().nullable()();
  TextColumn get summary => text().nullable()();
  IntColumn get pageCount => integer().nullable()();
  TextColumn get writer => text().nullable()();
  TextColumn get penciller => text().nullable()();
  TextColumn get inker => text().nullable()();
  TextColumn get colorist => text().nullable()();
  TextColumn get letterer => text().nullable()();
  TextColumn get editor => text().nullable()();
  TextColumn get coverArtist => text().nullable()();
  IntColumn get currentPage => integer().withDefault(const Constant(0))();
  RealColumn get lastRead => real().nullable()();
  TextColumn get sourceUrl => text().nullable()();
  TextColumn get status => text().nullable()();
  TextColumn get manga => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get imprint => text().nullable()();
  TextColumn get genre => text().nullable()();
  TextColumn get web => text().nullable()();
}

class Feeds extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get url => text()();
  TextColumn get authType => text().withDefault(const Constant('none'))();
  TextColumn get username => text().nullable()();
  TextColumn get password => text().nullable()();
  TextColumn get bearerToken => text().nullable()();
  TextColumn get apiKey => text().nullable()();
  TextColumn get iconUrl => text().nullable()();
  BoolColumn get verifySsl => boolean().withDefault(const Constant(true))();
  TextColumn get pagingMode => text().withDefault(const Constant('scrolled'))();
  BoolColumn get skipDetailView => boolean().withDefault(const Constant(false))();

  /// Python search_history and pinned_searches: JSON lists of queries,
  /// newest search first (schema 2).
  TextColumn get searchHistory => text().withDefault(const Constant(kEmptyJsonList))();
  TextColumn get pinnedSearches => text().withDefault(const Constant(kEmptyJsonList))();

  /// Python custom_headers: a JSON object of headers sent with every
  /// request to the catalog (schema 3).
  TextColumn get customHeaders => text().withDefault(const Constant(kEmptyJsonObject))();

  /// The names of groups shown collapsed on every page of the catalog
  /// (a group it repeats on each): a JSON list (schema 4).
  TextColumn get collapsedGroups => text().withDefault(const Constant(kEmptyJsonList))();

  /// What a book's title leads with: the server's title as sent, or its
  /// series and number (kLabelFocusSent, kLabelFocusSeries; schema 5).
  TextColumn get labelFocus => text().withDefault(const Constant(kLabelFocusSent))();

  /// The kind of feed the catalog answered with last (kFeedKindOpds2,
  /// kFeedKindOpds12); null until one of its pages loads or it is tested
  /// (schema 6).
  TextColumn get feedKind => text().nullable()();

  /// How the catalog's sections are laid out: cards, navigation as lists
  /// (OPDS 2), or all lists (kCatalogLayoutCards, kCatalogLayoutMixed,
  /// kCatalogLayoutLists; schema 7).
  TextColumn get layout => text().withDefault(const Constant(kCatalogLayoutMixed))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A catalog's label focus: a book's title as the server sends it, or
/// its series and number first (the server's title under it).
const String kLabelFocusSent = 'sent';
const String kLabelFocusSeries = 'series';

/// A catalog's layout: every section as cards; an OPDS 2 catalog's
/// navigation as lists, its books as cards (the default, as most OPDS 2
/// readers); every section as lists (books as rows too; carousels too).
const String kCatalogLayoutCards = 'cards';
const String kCatalogLayoutMixed = 'mixed';
const String kCatalogLayoutLists = 'lists';
const Set<String> kCatalogLayouts = {kCatalogLayoutCards, kCatalogLayoutMixed, kCatalogLayoutLists};

/// A catalog's kind of feed: OPDS 2 (JSON) or OPDS 1.2 (Atom).
const String kFeedKindOpds2 = 'opds2';
const String kFeedKindOpds12 = 'opds12';

@DriftDatabase(tables: [Comics, Feeds])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          // 2: a feed's search history and pinned searches.
          if (from < 2) {
            await m.addColumn(feeds, feeds.searchHistory);
            await m.addColumn(feeds, feeds.pinnedSearches);
          }
          // 3: a feed's custom headers.
          if (from < 3) await m.addColumn(feeds, feeds.customHeaders);
          // 4: the groups a feed shows collapsed.
          if (from < 4) await m.addColumn(feeds, feeds.collapsedGroups);
          // 5: a feed's label focus.
          if (from < 5) await m.addColumn(feeds, feeds.labelFocus);
          // 6: the kind of feed a catalog answers with.
          if (from < 6) await m.addColumn(feeds, feeds.feedKind);
          // 7: a feed's layout.
          if (from < 7) await m.addColumn(feeds, feeds.layout);
        },
      );

  /// [feedId]'s recent searches (newest first) and pinned ones.
  Future<({List<String> history, List<String> pinned})> searchListsOf(String feedId) async {
    final f = await getFeedById(feedId);
    return (history: _queries(f?.searchHistory), pinned: _queries(f?.pinnedSearches));
  }

  /// Stores [feedId]'s search lists.
  Future<void> setSearchLists(String feedId, {List<String>? history, List<String>? pinned}) =>
      (update(feeds)..where((f) => f.id.equals(feedId))).write(FeedsCompanion(
        searchHistory: history == null ? const Value.absent() : Value(jsonEncode(history)),
        pinnedSearches: pinned == null ? const Value.absent() : Value(jsonEncode(pinned)),
      ));

  /// The names of the groups [feedId] shows collapsed on every page.
  Future<Set<String>> collapsedGroupsOf(String feedId) async =>
      _queries((await getFeedById(feedId))?.collapsedGroups).toSet();

  /// Stores [feedId]'s always-collapsed groups.
  Future<void> setCollapsedGroups(String feedId, Set<String> names) =>
      (update(feeds)..where((f) => f.id.equals(feedId))).write(FeedsCompanion(collapsedGroups: Value(jsonEncode(names.toList()))));

  static List<String> _queries(String? json) {
    if (json == null || json.isEmpty) return [];
    try {
      return [for (final q in jsonDecode(json) as List) if (q is String) q];
    } catch (_) {
      return [];
    }
  }

  // Query helpers for scanning and database updates
  Future<List<Comic>> getAllComics() {
    return select(comics).get();
  }

  Stream<List<Comic>> watchAllComics() {
    return select(comics).watch();
  }

  Future<void> upsertComic(ComicsCompanion companion) {
    return into(comics).insertOnConflictUpdate(companion);
  }

  /// Python update_progress: at [page], read now.
  Future<int> updateComicProgress(int id, int page) {
    return (update(comics)..where((c) => c.id.equals(id))).write(
      ComicsCompanion(
        currentPage: Value(page),
        lastRead: Value(_nowSeconds()),
      ),
    );
  }

  /// Python mark_as_read: at its last page (kUnknownPageCount when that
  /// is not known), read now (seconds, as Python's time.time()).
  Future<int> markRead(Comic comic) => (update(comics)..where((c) => c.id.equals(comic.id))).write(
        ComicsCompanion(
          currentPage: Value(comic.pageCount ?? kUnknownPageCount),
          lastRead: Value(_nowSeconds()),
        ),
      );

  /// Python mark_as_unread: back to the start.
  Future<int> markUnread(Comic comic) =>
      (update(comics)..where((c) => c.id.equals(comic.id))).write(const ComicsCompanion(currentPage: Value(0)));

  /// Python set_source_url: the comic at [filePath] came from [url] (a
  /// catalog's download link), for finding a catalog book's library copy.
  Future<int> setSourceUrl(String filePath, String url) =>
      (update(comics)..where((c) => c.filePath.equals(filePath))).write(ComicsCompanion(sourceUrl: Value(url)));

  Future<int> removeMissingComics(List<String> currentPaths) {
    return (delete(comics)..where((t) => t.filePath.isNotIn(currentPaths))).go();
  }

  /// A comic moved from [from] to [to]: its row (and progress) follows.
  Future<int> renameComicPath(String from, String to) {
    return (update(comics)..where((t) => t.filePath.equals(from))).write(ComicsCompanion(filePath: Value(to)));
  }

  Future<int> deleteComic(String filePath) {
    return (delete(comics)..where((t) => t.filePath.equals(filePath))).go();
  }

  // Feed management query helpers
  Future<Feed?> getFeedById(String id) {
    return (select(feeds)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Stream<List<Feed>> watchAllFeeds() {
    return select(feeds).watch();
  }

  Future<void> upsertFeed(FeedsCompanion companion) {
    return into(feeds).insertOnConflictUpdate(companion);
  }

  /// Saves only the paging mode of feed [id] ("scrolled" or "paged").
  /// (Browsers of sub-folders carry a copy of the feed with the folder's
  /// URL, so writing the whole row would overwrite the feed's URL.)
  Future<void> setFeedPagingMode(String id, String mode) {
    return (update(feeds)..where((f) => f.id.equals(id))).write(FeedsCompanion(pagingMode: Value(mode)));
  }

  /// Saves only feed [id]'s Skip Book Details (View Options).
  Future<void> setFeedSkipDetailView(String id, bool skip) {
    return (update(feeds)..where((f) => f.id.equals(id))).write(FeedsCompanion(skipDetailView: Value(skip)));
  }

  /// Saves only feed [id]'s label focus (View Options).
  Future<void> setFeedLabelFocus(String id, String focus) {
    return (update(feeds)..where((f) => f.id.equals(id))).write(FeedsCompanion(labelFocus: Value(focus)));
  }

  /// Saves only feed [id]'s layout (View Options).
  Future<void> setFeedLayout(String id, String layout) {
    return (update(feeds)..where((f) => f.id.equals(id))).write(FeedsCompanion(layout: Value(layout)));
  }

  /// Saves only the kind of feed [id] answered with (kFeedKindOpds2,
  /// kFeedKindOpds12).
  Future<void> setFeedKind(String id, String kind) {
    return (update(feeds)..where((f) => f.id.equals(id))).write(FeedsCompanion(feedKind: Value(kind)));
  }

  /// Saves only the icon URL of feed [id] (found in the background after
  /// the catalog is saved).
  Future<void> setFeedIconUrl(String id, String? url) {
    return (update(feeds)..where((f) => f.id.equals(id))).write(FeedsCompanion(iconUrl: Value(url)));
  }

  Future<int> deleteFeed(String id) {
    return (delete(feeds)..where((t) => t.id.equals(id))).go();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final file = File(p.join(await appDataDir(), kDatabaseFile));
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    return NativeDatabase.createInBackground(file);
  });
}
