// The view reload and the library scan have their own icons, and each
// name has its drawing among the app's icons.

import 'dart:io';

import 'package:comiccatcher_flutter/ui/screens/feed_browser_view.dart';
import 'package:comiccatcher_flutter/ui/screens/library_tab.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reload and library scan: distinct icons, both drawn', () {
    expect(kReloadIcon, isNot(kScanLibraryIcon));
    for (final name in [kReloadIcon, kScanLibraryIcon]) {
      expect(File('assets/icons/$name.svg').existsSync(), isTrue, reason: name);
    }
  });

  test('the icons third-party licences are with them', () {
    final notice = File('assets/icons/LICENSES.txt').readAsStringSync();
    expect(notice, contains('ISC License'), reason: 'Lucide (folder_sync)');
    expect(notice, contains('Cole Bemis'), reason: 'Feather');
  });
}
