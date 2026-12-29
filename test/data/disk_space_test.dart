// The storage figures: df's answer read, low space told, a folder's files
// counted (comics or not) with its partition's space.

import 'dart:io';

import 'package:comiccatcher_flutter/data/local/storage_usage.dart';
import 'package:comiccatcher_flutter/data/platform/disk_space.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test("df -Pk: the partition's line, in 1024-byte blocks (Linux and macOS alike)", () {
    const linux = 'Filesystem     1024-blocks      Used Available Capacity Mounted on\n'
        '/dev/sda1        274086172 240287708  19802792      93% /\n';
    expect(parseDf(linux), const DiskSpace(free: 19802792 * 1024, total: 274086172 * 1024));
    const mac = 'Filesystem   1024-blocks      Used Available Capacity  Mounted on\n'
        '/dev/disk3s5   971350180 600000000 300000000    67%    /System/Volumes/Data\n';
    expect(parseDf(mac), const DiskSpace(free: 300000000 * 1024, total: 971350180 * 1024));
    expect(parseDf('df: /nowhere: No such file or directory'), isNull);
  });

  test('low: under 5% of it free, but at least 1 GB and at most 10 GB', () {
    const gb = 1 << 30;
    expect(const DiskSpace(free: 4 * gb, total: 100 * gb).low, isTrue, reason: '5% of a phone');
    expect(const DiskSpace(free: 5 * gb, total: 100 * gb).low, isFalse);
    expect(const DiskSpace(free: 10 * gb - 1, total: 4000 * gb).low, isTrue, reason: "a big drive's: 10 GB, not 200");
    expect(const DiskSpace(free: 10 * gb, total: 4000 * gb).low, isFalse);
    expect(const DiskSpace(free: gb - 1, total: 16 * gb).low, isTrue, reason: '1 GB of a small one: before 5%');
    expect(const DiskSpace(free: gb, total: 16 * gb).low, isFalse);
  });

  test("low for the app: low, and the app's own use at least half of what is free", () {
    const mb = 1 << 20;
    const low = DiskSpace(free: 500 * mb, total: 100000 * mb);
    expect(low.lowFor(250 * mb), isTrue);
    expect(low.lowFor(250 * mb - 1), isFalse, reason: 'clearing would hardly help');
    expect(const DiskSpace(free: 50000 * mb, total: 100000 * mb).lowFor(500000 * mb), isFalse, reason: 'not low');
  });

  test("a folder's size leaves hidden ones out (iOS's Recently Deleted); that folder sized on its own", () async {
    final dir = Directory.systemTemp.createTempSync('cc_size');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/A.cbz').writeAsBytesSync(List.filled(300, 0));
    Directory('${dir.path}/$kIosTrashFolder/Old #1').createSync(recursive: true);
    File('${dir.path}/$kIosTrashFolder/Old #1/page.jpg').writeAsBytesSync(List.filled(40, 0));
    File('${dir.path}/.DS_Store').writeAsBytesSync(List.filled(5, 0));
    expect(await folderSize(dir.path), 300);
    expect(await folderSize('${dir.path}/$kIosTrashFolder'), 40);
  });

  test("the library folder's files, comics or not, and their bytes; hidden ones left out", () async {
    final dir = Directory.systemTemp.createTempSync('cc_usage');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/A.cbz').writeAsBytesSync(List.filled(300, 0));
    Directory('${dir.path}/Sub').createSync();
    File('${dir.path}/Sub/notes.txt').writeAsBytesSync(List.filled(50, 0));
    File('${dir.path}/.hidden').writeAsBytesSync(List.filled(7, 0));
    SharedPreferences.setMockInitialValues({kSettingLibraryDir: dir.path});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(container.dispose);
    final sub = container.listen(libraryFolderUsageProvider, (_, _) {});
    addTearDown(sub.close);
    final usage = await container.read(libraryFolderUsageProvider.future);
    expect((usage.files, usage.bytes), (2, 350));
    expect(usage.space, isNotNull, reason: "a folder of the user's: its partition's space");
  });
}
