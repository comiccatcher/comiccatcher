// For library widget tests not about scanning: the scan when the library
// opens does nothing. (A real scan's file checks don't finish in a widget
// test's fake time, and its progress overlay would stay up.)

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/local/library_scanner.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class _NoScan extends ScanNotifier {
  _NoScan(AppDatabase db) : super(LibraryScanner(db: db, libraryDir: ''));

  @override
  Future<void> scan() async {}
}

/// The override: scanStateProvider with a scan that does nothing.
Override noScan(AppDatabase db) => scanStateProvider.overrideWith((ref) => _NoScan(db));
