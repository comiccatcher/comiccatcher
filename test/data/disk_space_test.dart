// The storage figures: df's answer read, partitions told apart by their
// space, a folder's files counted (comics or not).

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

  test('one partition for app data and library when they share it; else one each', () {
    const a = DiskSpace(free: 10, total: 100), b = DiskSpace(free: 20, total: 200);
    final shared = partitionsOf(a, a);
    expect(shared, hasLength(1));
    expect((shared.single.appData, shared.single.library), (true, true));
    final apart = partitionsOf(a, b);
    expect([for (final x in apart) (x.space, x.appData, x.library)], [(a, true, false), (b, false, true)]);
    expect(partitionsOf(a, null).single.library, isFalse, reason: 'a granted folder: no partition to ask');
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
  });
}
