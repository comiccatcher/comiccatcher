// The Ubuntu launcher entry: written at startup so ComicCatcher is in the
// app grid and GNOME's dock shows its icon for the running window (on
// Wayland GNOME ignores the window's own icon and matches the window's
// app id to a launcher file of the same name).
//
// port: main.py (_ensure_desktop_entry)

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// The window's app id: APPLICATION_ID in linux/CMakeLists.txt (the runner
/// sets it with g_set_prgname). The launcher file is named after it.
const String kLinuxAppId = 'com.comiccatcher.comiccatcher_flutter';

/// The app icon in the bundle, beside the executable (as the runner finds it).
const List<String> kBundleIconPath = ['data', 'flutter_assets', 'assets', 'app_icon.png'];

/// The user's launcher folder, under their home.
const List<String> kUserApplicationsPath = ['.local', 'share', 'applications'];

/// Where an AppImage's icon is copied (its own files go when it quits).
const List<String> kUserIconsPath = ['.local', 'share', 'icons'];

/// Where an installed package (our .deb) puts its launcher entry.
const List<String> kSystemApplicationsDirs = ['/usr/share/applications', '/usr/local/share/applications'];

/// Set by an AppImage's runtime: the .AppImage file being run.
const String kAppImageEnv = 'APPIMAGE';

/// The launcher's name: apart from the Python app's "ComicCatcher" while
/// both are installed.
const String kLauncherName = 'ComicCatcher2';

/// The launcher entry for the app at [exePath] with the icon at [iconPath].
String desktopEntryText({required String exePath, required String iconPath}) => [
      '[Desktop Entry]',
      'Version=1.0',
      'Type=Application',
      'Name=$kLauncherName',
      'Comment=OPDS Comic Reader for Codex, Komga and Stump',
      'Icon=$iconPath',
      'Exec="$exePath"',
      'Terminal=false',
      'Categories=Graphics;Viewer;',
      'StartupWMClass=$kLinuxAppId',
      'StartupNotify=true',
      '',
    ].join('\n');

/// Writes the launcher entry into [applicationsDir] when it is missing or
/// different (another build ran last); true if it wrote. Failures are
/// ignored, as in Python: the app runs without it.
///
/// Run from an AppImage ([appImagePath]), the entry runs the .AppImage file
/// and its icon is copied into [iconsDir]: the AppImage's own files are
/// mounted only while it runs.
///
/// With the package installed (its entry in one of [systemApplicationsDirs]),
/// none is written, and one written before is removed: a user entry of the
/// same name would hide the package's.
Future<bool> ensureDesktopEntry({
  String? exePath,
  String? appImagePath,
  String? applicationsDir,
  String? iconsDir,
  List<String> systemApplicationsDirs = kSystemApplicationsDirs,
  Future<void> Function(String dir)? refresh,
}) async {
  try {
    final home = Platform.environment['HOME'] ?? '';
    final dir = applicationsDir ?? p.joinAll([home, ...kUserApplicationsPath]);
    final file = File(p.join(dir, '$kLinuxAppId.desktop'));
    if (systemApplicationsDirs.any((d) => File(p.join(d, '$kLinuxAppId.desktop')).existsSync())) {
      if (file.existsSync()) {
        await file.delete();
        await (refresh ?? _updateDesktopDatabase)(dir);
      }
      return false;
    }
    final exe = exePath ?? Platform.resolvedExecutable;
    final appImage = appImagePath ?? Platform.environment[kAppImageEnv];
    var icon = p.joinAll([p.dirname(exe), ...kBundleIconPath]);
    if (!File(icon).existsSync()) return false;
    if (appImage != null) {
      final kept = File(p.join(iconsDir ?? p.joinAll([home, ...kUserIconsPath]), '$kLinuxAppId.png'));
      final bytes = File(icon).readAsBytesSync();
      if (!kept.existsSync() || !listEquals(kept.readAsBytesSync(), bytes)) {
        await kept.parent.create(recursive: true);
        await kept.writeAsBytes(bytes);
      }
      icon = kept.path;
    }
    final text = desktopEntryText(exePath: appImage ?? exe, iconPath: icon);
    if (file.existsSync() && file.readAsStringSync() == text) return false;
    await Directory(dir).create(recursive: true);
    await file.writeAsString(text);
    await (refresh ?? _updateDesktopDatabase)(dir);
    return true;
  } catch (_) {
    return false;
  }
}

/// Python: update-desktop-database on the folder (refreshes the app grid).
Future<void> _updateDesktopDatabase(String dir) async {
  await Process.run('update-desktop-database', [dir]).timeout(const Duration(seconds: 5));
}
