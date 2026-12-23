import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

/// Now, as last_read holds it: seconds since the epoch (Python
/// time.time()).
double _nowSeconds() => DateTime.now().millisecondsSinceEpoch / Duration.millisecondsPerSecond;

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

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Comics, Feeds])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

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
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'comiccatcher', 'comiccatcher.sqlite'));
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    return NativeDatabase.createInBackground(file);
  });
}
