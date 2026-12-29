// The library scan's state, as the scan dialog reads it: the scanner's
// stages passed along.

import 'package:comiccatcher_flutter/data/local/database.dart';
import 'package:comiccatcher_flutter/data/local/library_scanner.dart';
import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reports [steps] as its progress, reading nothing.
class _Steps extends LibraryScanner {
  final List<(int, int, ScanPhase)> steps;
  final List<ScanState> seen = [];
  late ScanNotifier notifier;
  _Steps(AppDatabase db, this.steps) : super(db: db, libraryDir: '');

  @override
  Future<bool> scan() async {
    seen.add(notifier.state);
    for (final (current, total, phase) in steps) {
      onProgress(current, total, phase);
      seen.add(notifier.state);
    }
    onFinished(false);
    return false;
  }
}

void main() {
  test("the scanner's stages, as the dialog reads them; not scanning once done", () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final scanner = _Steps(db, [(0, 0, ScanPhase.discovering), (1, 4, ScanPhase.updating)]);
    final notifier = scanner.notifier = ScanNotifier(scanner);
    addTearDown(notifier.dispose);
    await notifier.scan();
    expect([for (final s in scanner.seen) (s.isScanning, s.current, s.total, s.phase)], [
      (true, 0, 0, ScanPhase.starting),
      (true, 0, 0, ScanPhase.discovering),
      (true, 1, 4, ScanPhase.updating),
    ]);
    expect(notifier.state.isScanning, isFalse);
  });
}
