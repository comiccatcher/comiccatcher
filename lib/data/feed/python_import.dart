// The Python app's catalogs (ComicCatcher 0.7), imported once into this
// one: its feeds.json, read from its settings folder (still there after it
// is uninstalled), and its library folder from its settings.json.
// port: comiccatcher config.py get_config_dir, FEEDS_FILE, SETTINGS_FILE;
//       models/feed.py FeedProfile.

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/feed/feed_reconciler.dart';
import '../images/feed_icon_store.dart';
import '../local/database.dart';
import '../opds/opds_http.dart';
import 'feed_session.dart' show kPagingModePaged, kPagingModeScrolled;
import 'feed_save.dart';

/// The Python app's settings folder's name, and its files.
const String kPythonAppFolder = 'comiccatcher';
const String kPythonFeedsFile = 'feeds.json';
const String kPythonSettingsFile = 'settings.json';
const String _kPythonLibraryKey = 'library_dir';

/// One of the Python app's catalogs.
class PythonFeed {
  final String id;
  final FeedDraft draft;
  final List<String> searchHistory;
  final List<String> pinnedSearches;
  const PythonFeed(this.id, this.draft, {this.searchHistory = const [], this.pinnedSearches = const []});
}

/// What the Python app left: its catalogs, and its library folder.
class PythonImport {
  final List<PythonFeed> feeds;
  final String? libraryDir;
  const PythonImport(this.feeds, this.libraryDir);
}

/// Where the Python app kept its settings, most likely first: on Windows
/// %APPDATA%; on macOS Application Support; elsewhere XDG_CONFIG_HOME,
/// then ~/.config (a Flatpak's XDG_CONFIG_HOME is its own).
List<String> pythonConfigDirs(Map<String, String> env, {required bool windows, required bool macos}) {
  final home = env[windows ? 'USERPROFILE' : 'HOME'];
  if (windows) {
    final appData = env['APPDATA'] ?? (home == null ? null : p.join(home, 'AppData', 'Roaming'));
    return [if (appData != null) p.join(appData, kPythonAppFolder)];
  }
  if (macos) return [if (home != null) p.join(home, 'Library', 'Application Support', kPythonAppFolder)];
  return [
    if (env['XDG_CONFIG_HOME'] case final xdg? when xdg.isNotEmpty) p.join(xdg, kPythonAppFolder),
    if (home != null) p.join(home, '.config', kPythonAppFolder),
  ];
}

/// The Python app's catalogs and library folder, from the first of [dirs]
/// holding its feeds.json; null when none does, or it holds no catalogs
/// (or can't be read).
Future<PythonImport?> readPythonImport(List<String> dirs) async {
  for (final dir in dirs) {
    final feedsFile = File(p.join(dir, kPythonFeedsFile));
    if (!await feedsFile.exists()) continue;
    try {
      final feeds = [
        for (final entry in jsonDecode(await feedsFile.readAsString()) as List)
          if (_feed(entry) case final feed?) feed,
      ];
      if (feeds.isEmpty) return null;
      return PythonImport(feeds, await _libraryDir(File(p.join(dir, kPythonSettingsFile))));
    } on FormatException {
      return null;
    } on FileSystemException {
      return null;
    } on TypeError {
      return null;
    }
  }
  return null;
}

/// The Python app's catalogs and library folder on this computer (the
/// desktops only: it ran nowhere else).
Future<PythonImport?> findPythonImport() async {
  if (!(Platform.isLinux || Platform.isWindows || Platform.isMacOS)) return null;
  return readPythonImport(
      pythonConfigDirs(Platform.environment, windows: Platform.isWindows, macos: Platform.isMacOS));
}

/// A FeedProfile (its JSON), or null when it lacks a name or address.
PythonFeed? _feed(Object? entry) {
  if (entry is! Map) return null;
  String? text(String key) => entry[key] is String ? entry[key] as String : null;
  List<String> list(String key) => [for (final v in (entry[key] as List?) ?? const []) if (v is String) v];
  final id = text('id'), name = text('name'), url = text('url');
  if (id == null || name == null || url == null || name.trim().isEmpty || url.trim().isEmpty) return null;
  const auths = {kAuthNone, kAuthBasic, kAuthBearer, kAuthApiKey};
  final auth = text('auth_type');
  return PythonFeed(
    id,
    FeedDraft(
      name: name,
      url: url,
      authType: auths.contains(auth) ? auth! : kAuthNone,
      username: text('username'),
      password: text('password'),
      bearerToken: text('bearer_token'),
      apiKey: text('api_key'),
      customHeaders: {
        for (final MapEntry(:key, :value) in ((entry['custom_headers'] as Map?) ?? const {}).entries)
          if (key is String && value is String) key: value,
      },
      verifySsl: entry['verify_ssl'] is bool ? entry['verify_ssl'] as bool : true,
      pagingMode: text('paging_mode') == kPagingModePaged ? kPagingModePaged : kPagingModeScrolled,
      skipDetailView: entry['skip_detail_view'] == true,
    ),
    searchHistory: list('search_history'),
    pinnedSearches: list('pinned_searches'),
  );
}

/// The library folder in the Python app's settings, if any.
Future<String?> _libraryDir(File settings) async {
  try {
    final dir = (jsonDecode(await settings.readAsString()) as Map)[_kPythonLibraryKey];
    return dir is String && dir.isNotEmpty ? dir : null;
  } on FileSystemException {
    return null; // no settings: the folder isn't offered
  } on FormatException {
    return null;
  } on TypeError {
    return null; // not the settings' shape
  }
}

/// Adds [import]'s catalogs to [db], with their searches; one whose
/// address (normalised) is among [existing] is left out. Returns how
/// many were added.
Future<int> importPythonFeeds(AppDatabase db, FeedIconStore icons, PythonImport import, List<Feed> existing) async {
  final known = {for (final f in existing) FeedReconciler.normalizeUrl(f.url)};
  var added = 0;
  for (final feed in import.feeds) {
    if (!known.add(FeedReconciler.normalizeUrl(feed.draft.url))) continue;
    final taken = await db.getFeedById(feed.id) != null;
    final id = await saveFeed(db, icons, feed.draft, id: taken ? null : feed.id);
    await db.setSearchLists(id, history: feed.searchHistory, pinned: feed.pinnedSearches);
    added++;
  }
  return added;
}
