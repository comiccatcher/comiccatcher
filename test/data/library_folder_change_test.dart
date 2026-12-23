// A new library folder is scanned (Python _on_library_path_changed ->
// set_dirty -> refresh_and_scan): its comics come in, the old folder's
// go. A change while a scan runs is scanned once it ends.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A folder holding one small .cbz, [name].
Directory _folderWith(String name) {
  final dir = Directory.systemTemp.createTempSync('cc_folder_change');
  addTearDown(() => dir.deleteSync(recursive: true));
  final page = [0, 1, 2, 3];
  final zip = ZipEncoder().encode(Archive()..addFile(ArchiveFile('page_01.jpg', page.length, page)));
  File('${dir.path}/$name').writeAsBytesSync(zip!);
  return dir;
}

Future<List<String>> _paths(AppDatabase db) async => [for (final c in await db.getAllComics()) c.filePath];

/// Until no scan runs and none is waiting.
Future<void> _scansDone(ProviderContainer c) async {
  for (var i = 0; i < 200 && c.read(scanStateProvider).isScanning; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  await Future<void>.delayed(const Duration(milliseconds: 50));
  expect(c.read(scanStateProvider).isScanning, isFalse);
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late Directory first;
  late Directory second;

  setUp(() async {
    first = _folderWith('first.cbz');
    second = _folderWith('second.cbz');
    SharedPreferences.setMockInitialValues({kSettingLibraryDir: first.path});
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(overrides: [
      sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
      databaseProvider.overrideWithValue(db),
    ]);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('changing the folder scans the new one', () async {
    await container.read(scanStateProvider.notifier).scan();
    expect(await _paths(db), ['${first.path}/first.cbz']);

    await container.read(settingsProvider.notifier).setLibraryDir(second.path);
    await _scansDone(container);
    expect(await _paths(db), ['${second.path}/second.cbz']);
  });

  test('a change while a scan runs is scanned after it', () async {
    final scanning = container.read(scanStateProvider.notifier).scan();
    expect(container.read(scanStateProvider).isScanning, isTrue);
    await container.read(settingsProvider.notifier).setLibraryDir(second.path);
    await scanning;
    await _scansDone(container);
    expect(await _paths(db), ['${second.path}/second.cbz']);
  });
}
