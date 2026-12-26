// The Ubuntu launcher entry: pointing at the running build and its icon,
// written only when it changes.

import 'dart:io';

import 'package:comiccatcher_flutter/ui/platform/linux_launcher.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('launcher_test'));
  tearDown(() => tmp.deleteSync(recursive: true));

  /// A bundle at [name]: its executable path, with the icon beside it.
  String bundle(String name) {
    final exe = p.join(tmp.path, name, 'comiccatcher_flutter');
    File(p.joinAll([p.dirname(exe), ...kBundleIconPath])).createSync(recursive: true);
    return exe;
  }

  test("the entry names the app id, the build's executable and its icon", () async {
    final exe = bundle('release');
    final apps = p.join(tmp.path, 'applications');
    var refreshed = 0;
    expect(await ensureDesktopEntry(exePath: exe, applicationsDir: apps, systemApplicationsDirs: const [], refresh: (_) async => refreshed++), isTrue);
    final text = File(p.join(apps, '$kLinuxAppId.desktop')).readAsStringSync();
    expect(text, contains('Exec="$exe"'));
    expect(text, contains('Icon=${p.joinAll([p.dirname(exe), ...kBundleIconPath])}'));
    expect(text, contains('StartupWMClass=$kLinuxAppId'));
    expect(text, contains('Name=$kLauncherName'));
    expect(refreshed, 1);
  });

  test('rewritten only when another build runs', () async {
    final apps = p.join(tmp.path, 'applications');
    var refreshed = 0;
    Future<void> count(String _) async => refreshed++;
    final release = bundle('release');
    expect(await ensureDesktopEntry(exePath: release, applicationsDir: apps, systemApplicationsDirs: const [], refresh: count), isTrue);
    expect(await ensureDesktopEntry(exePath: release, applicationsDir: apps, systemApplicationsDirs: const [], refresh: count), isFalse);
    expect(await ensureDesktopEntry(exePath: bundle('debug'), applicationsDir: apps, systemApplicationsDirs: const [], refresh: count), isTrue);
    expect(refreshed, 2);
  });

  test('from an AppImage: runs the .AppImage, with its icon copied out of the mount', () async {
    final mounted = bundle('mount');
    final apps = p.join(tmp.path, 'applications');
    final icons = p.join(tmp.path, 'icons');
    const appImage = '/home/u/Apps/ComicCatcher-1.0.0-x86_64.AppImage';
    await ensureDesktopEntry(
        exePath: mounted, appImagePath: appImage, applicationsDir: apps, iconsDir: icons, systemApplicationsDirs: const [], refresh: (_) async {});
    final text = File(p.join(apps, '$kLinuxAppId.desktop')).readAsStringSync();
    final kept = p.join(icons, '$kLinuxAppId.png');
    expect(text, contains('Exec="$appImage"'));
    expect(text, contains('Icon=$kept'));
    expect(File(kept).existsSync(), isTrue);
    expect(text, isNot(contains(p.dirname(mounted))), reason: 'the mount goes when the AppImage quits');
  });

  test('with the package installed: none written, and an old one removed', () async {
    final apps = p.join(tmp.path, 'applications');
    final system = p.join(tmp.path, 'system');
    File(p.join(system, '$kLinuxAppId.desktop')).createSync(recursive: true);
    final exe = bundle('release');
    await ensureDesktopEntry(exePath: exe, applicationsDir: apps, systemApplicationsDirs: const [], refresh: (_) async {});
    final user = File(p.join(apps, '$kLinuxAppId.desktop'));
    expect(user.existsSync(), isTrue);
    expect(await ensureDesktopEntry(exePath: exe, applicationsDir: apps, systemApplicationsDirs: [system], refresh: (_) async {}),
        isFalse);
    expect(user.existsSync(), isFalse);
  });

  test('no icon (not a bundle, e.g. flutter test): nothing written', () async {
    final apps = p.join(tmp.path, 'applications');
    expect(await ensureDesktopEntry(exePath: p.join(tmp.path, 'bare', 'x'), applicationsDir: apps, systemApplicationsDirs: const []),
        isFalse);
    expect(Directory(apps).existsSync(), isFalse);
  });
}
