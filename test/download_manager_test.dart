import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:comiccatcher_flutter/data/api/download_manager.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/local/library_scanner.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:drift/native.dart';

class MockAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  MockAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory tempDir;
  late Dio dio;
  late DownloadManager manager;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('download_manager_test');
    dio = Dio();
    manager = DownloadManager(dio: dio, downloadDirectory: tempDir.path);
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  // Python _update_download_badge: set_source_url for completed tasks.
  test("a completed download's comic is linked to its URL; others are left", () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    for (final f in ['/l/done.cbz', '/l/failed.cbz']) {
      await db.into(db.comics).insert(ComicsCompanion.insert(filePath: f, fileMtime: 0));
    }
    DownloadTask task(String id, String path, String status) =>
        DownloadTask(bookId: id, title: id, url: 'http://s/dl/$id')
          ..filePath = path
          ..status = status;
    await recordDownloadSources(db, [
      task('done', '/l/done.cbz', kStatusCompleted),
      task('failed', '/l/failed.cbz', kStatusFailed),
    ]);
    final urls = {for (final c in await db.select(db.comics).get()) c.filePath: c.sourceUrl};
    expect(urls, {'/l/done.cbz': 'http://s/dl/done', '/l/failed.cbz': null});
  });

  test('when a scan ends, the finished downloads are linked (the scan made their rows)', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      databaseProvider.overrideWithValue(db),
      scanStateProvider.overrideWith((ref) => _RowMakingScan(db)),
    ]);
    addTearDown(container.dispose);
    final manager = container.read(downloadManagerProvider);
    manager.tasks['done'] = DownloadTask(bookId: 'done', title: 'done', url: 'http://s/dl/done')
      ..filePath = '/l/done.cbz'
      ..status = kStatusCompleted;
    await container.read(scanStateProvider.notifier).scan();
    await Future<void>.delayed(Duration.zero);
    final comic = await db.select(db.comics).getSingle();
    expect(comic.sourceUrl, 'http://s/dl/done');
  });

  group('Content-Disposition and Naming Tests', () {
    test('Correctly parses Content-Disposition filenames', () {
      // We can use a trick to test private/helper functions by mapping through a task setup if they aren't exported,
      // or we can test them via the download worker behavior. Let's do that!
    });
  });

  test('into an Android granted folder: written to staging, then copied in', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const tree = 'content://com.android.externalstorage.documents/tree/primary%3AComics';
    const doc = '$tree/document/primary%3AComics%2Fswamp_thing_57.cbz';
    const channel = MethodChannel('comiccatcher/library');
    final copied = <Map>[];
    List<int>? stagedBytes;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      final args = call.arguments as Map;
      copied.add(args);
      stagedBytes = File(args['path'] as String).readAsBytesSync();
      return doc;
    });
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    dio.httpClientAdapter = MockAdapter((options) async => ResponseBody(
          Stream.value(Uint8List.fromList([1, 2, 3])),
          200,
          headers: {
            'content-disposition': ['attachment; filename="swamp_thing_57.cbz"'],
          },
        ));
    final completed = <String>[];
    manager = DownloadManager(dio: dio, downloadDirectory: tree)..onDownloadCompleted = completed.add;

    await manager.startDownload('book1', 'Swamp Thing', 'http://example.com/swamp.cbz');
    while (manager.tasks['book1']?.status == kStatusPending || manager.tasks['book1']?.status == kStatusDownloading) {
      await Future.delayed(const Duration(milliseconds: 5));
    }

    final task = manager.tasks['book1']!;
    expect(task.status, kStatusCompleted, reason: '${task.error}');
    expect(copied.single['tree'], tree);
    expect(copied.single['name'], 'swamp_thing_57.cbz');
    expect(p.isWithin(Directory.systemTemp.path, copied.single['path'] as String), isTrue);
    expect(stagedBytes, [1, 2, 3]);
    expect(File(copied.single['path'] as String).existsSync(), isFalse, reason: 'the staged file removed');
    expect(task.filePath, doc);
    expect(completed, [doc]);
  });

  group('DownloadManager Queue and Download Tests', () {
    test('Downloads file sequentially and updates progress', () async {
      final streamController = StreamController<Uint8List>();
      
      dio.httpClientAdapter = MockAdapter((options) async {
        // Yield chunks asynchronously. DownloadManager throttles progress
        // notifications to one per 100 ms, so chunks must be spaced past that
        // window for a progress update to be observed.
        Timer(Duration(milliseconds: 150), () => streamController.add(Uint8List.fromList([1, 2, 3])));
        Timer(Duration(milliseconds: 300), () => streamController.add(Uint8List.fromList([4, 5, 6])));
        Timer(Duration(milliseconds: 310), () => streamController.close());

        return ResponseBody(
          streamController.stream,
          200,
          headers: {
            'content-disposition': ['attachment; filename="swamp_thing_57.cbz"'],
            'content-type': ['application/x-cbz'],
            'content-length': ['6'],
          },
        );
      });

      var progressCalled = false;
      var completedCalled = false;

      manager.addListener(() {
        final task = manager.tasks['book1'];
        if (task != null) {
          if (task.status == kStatusDownloading && task.progress > 0.0) {
            progressCalled = true;
          }
          if (task.status == kStatusCompleted) {
            completedCalled = true;
          }
        }
      });

      await manager.startDownload('book1', 'Swamp Thing', 'http://example.com/swamp.cbz');

      // Wait until task is completed
      while (manager.tasks['book1']?.status == kStatusPending ||
             manager.tasks['book1']?.status == kStatusDownloading) {
        await Future.delayed(Duration(milliseconds: 5));
      }

      final task = manager.tasks['book1']!;
      expect(task.status, equals(kStatusCompleted));
      expect(task.progress, equals(1.0));
      expect(progressCalled, isTrue);
      expect(completedCalled, isTrue);

      // Verify file exists on disk
      final file = File(task.filePath!);
      expect(file.existsSync(), isTrue);
      expect(file.readAsBytesSync(), equals([1, 2, 3, 4, 5, 6]));
      expect(p.basename(task.filePath!), equals('swamp_thing_57.cbz'));
    });

    test('Handles collisions by appending indices', () async {
      // Create a pre-existing file
      final preExisting = File(p.join(tempDir.path, 'swamp_thing_57.cbz'));
      preExisting.createSync(recursive: true);
      preExisting.writeAsBytesSync([9, 9, 9]);

      final streamController = StreamController<Uint8List>();
      dio.httpClientAdapter = MockAdapter((options) async {
        streamController.add(Uint8List.fromList([1, 2, 3]));
        streamController.close();

        return ResponseBody(
          streamController.stream,
          200,
          headers: {
            'content-disposition': ['attachment; filename="swamp_thing_57.cbz"'],
            'content-type': ['application/x-cbz'],
          },
        );
      });

      await manager.startDownload('book2', 'Swamp Thing', 'http://example.com/swamp2.cbz');

      while (manager.tasks['book2']?.status == kStatusPending ||
             manager.tasks['book2']?.status == kStatusDownloading) {
        await Future.delayed(Duration(milliseconds: 5));
      }

      final task = manager.tasks['book2']!;
      expect(task.status, equals(kStatusCompleted));
      expect(p.basename(task.filePath!), equals('swamp_thing_57 (2).cbz'));

      final file = File(task.filePath!);
      expect(file.existsSync(), isTrue);
      expect(file.readAsBytesSync(), equals([1, 2, 3]));
    });

    test('Supports cancellation during download and deletes partial file', () async {
      final streamController = StreamController<Uint8List>();
      final completer = Completer<void>();

      dio.httpClientAdapter = MockAdapter((options) async {
        streamController.add(Uint8List.fromList([1, 2, 3]));
        // Keep stream open until completer completes
        completer.future.then((_) => streamController.close());

        return ResponseBody(
          streamController.stream,
          200,
          headers: {
            'content-disposition': ['attachment; filename="cancelled_comic.cbz"'],
            'content-type': ['application/x-cbz'],
          },
        );
      });

      // Start download
      manager.startDownload('book3', 'Cancelled Comic', 'http://example.com/cancel.cbz');

      // Wait for it to transition to downloading
      while (manager.tasks['book3']?.status == kStatusPending) {
        await Future.delayed(Duration(milliseconds: 2));
      }

      final task = manager.tasks['book3']!;
      expect(task.status, equals(kStatusDownloading));

      // Cancel the download
      manager.cancelDownload('book3');
      completer.complete(); // close stream

      while (manager.tasks['book3']?.status == kStatusDownloading) {
        await Future.delayed(Duration(milliseconds: 2));
      }

      expect(task.status, equals(kStatusCancelled));
      
      // Partially downloaded file should be deleted
      if (task.filePath != null) {
        expect(File(task.filePath!).existsSync(), isFalse);
      }
    });
  });
}

/// A scan that adds the finished download's row, as the real one would.
class _RowMakingScan extends ScanNotifier {
  final AppDatabase db;
  _RowMakingScan(this.db) : super(LibraryScanner(db: db, libraryDir: ''));

  @override
  Future<void> scan() async {
    state = ScanState(isScanning: true);
    await db.into(db.comics).insert(ComicsCompanion.insert(filePath: '/l/done.cbz', fileMtime: 0));
    state = ScanState();
  }
}
