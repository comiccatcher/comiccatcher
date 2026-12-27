// The database and covers move once from their old place (under
// Documents) to the app's folder, never over what is already there.

import 'dart:io';

import 'package:comiccatcher_flutter/data/local/app_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late String from;
  late String to;

  setUp(() {
    root = Directory.systemTemp.createTempSync('cc_app_data');
    from = appDataDirIn(p.join(root.path, 'Documents'));
    to = appDataDirIn(p.join(root.path, 'support'));
  });
  tearDown(() => root.deleteSync(recursive: true));

  void write(String dir, String name, String text) {
    final f = File(p.join(dir, name));
    f.parent.createSync(recursive: true);
    f.writeAsStringSync(text);
  }

  String read(String dir, String name) => File(p.join(dir, name)).readAsStringSync();

  test('old data only: database, its companion and covers move; the old folder goes', () async {
    write(from, kDatabaseFile, 'db');
    write(from, '$kDatabaseFile-wal', 'wal');
    write(from, p.join(kLocalCoversFolder, '1.jpg'), 'cover');
    write(to, 'comiccatcher.log', 'log'); // the log is there already

    await moveOldAppData(from: from, to: to);

    expect(read(to, kDatabaseFile), 'db');
    expect(read(to, '$kDatabaseFile-wal'), 'wal');
    expect(read(to, p.join(kLocalCoversFolder, '1.jpg')), 'cover');
    expect(read(to, 'comiccatcher.log'), 'log');
    expect(Directory(from).existsSync(), isFalse);
  });

  test('a database already in the new place stays; the old one is left, not lost', () async {
    write(from, kDatabaseFile, 'old');
    write(from, '$kDatabaseFile-wal', 'old wal');
    write(from, p.join(kLocalCoversFolder, '1.jpg'), 'cover');
    write(to, kDatabaseFile, 'new');

    await moveOldAppData(from: from, to: to);

    expect(read(to, kDatabaseFile), 'new');
    expect(File(p.join(to, '$kDatabaseFile-wal')).existsSync(), isFalse,
        reason: "the old database's companion doesn't join the new database");
    expect(read(from, kDatabaseFile), 'old');
    expect(read(to, p.join(kLocalCoversFolder, '1.jpg')), 'cover');
  });

  test('nothing to move: no old folder, or the same folder', () async {
    await moveOldAppData(from: from, to: to);
    expect(Directory(to).existsSync(), isFalse);

    write(to, kDatabaseFile, 'db');
    await moveOldAppData(from: to, to: to);
    expect(read(to, kDatabaseFile), 'db');
  });

  test('an old folder with something else in it stays', () async {
    write(from, kDatabaseFile, 'db');
    write(from, 'notes.txt', 'mine');

    await moveOldAppData(from: from, to: to);

    expect(read(to, kDatabaseFile), 'db');
    expect(read(from, 'notes.txt'), 'mine');
  });
}
