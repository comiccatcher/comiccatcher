// The library in a folder the user granted the app (Android's Storage
// Access Framework): without "All files access", Android shows an app only
// the files it made itself, so another app's comics need such a grant. The
// grant is asked for when the folder is chosen and lasts across restarts.
//
// The library setting is then the grant's folder reference (a content://
// tree URI) and a comic's id its document reference. The native side is
// android/.../MainActivity.kt.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import 'library_store.dart';

const MethodChannel _channel = MethodChannel('comiccatcher/library');

/// Android's folder chooser, asking for a lasting grant; the folder's
/// reference, or null when cancelled. It opens at [current] when that is a
/// granted folder.
Future<String?> pickGrantedFolder(String current) =>
    _channel.invokeMethod<String>('pick', {'initial': isGrantedFolder(current) ? current : null});

/// Whether the device has Android's folder chooser (Google TV has none).
Future<bool> hasFolderChooser() async {
  try {
    return await _channel.invokeMethod<bool>('hasChooser') ?? true;
  } on PlatformException {
    return true;
  } on MissingPluginException {
    return true;
  }
}

/// Whether the library setting [root] is a granted folder.
bool isGrantedFolder(String root) => root.startsWith(kContentScheme);

/// How a granted folder's reference starts.
const String kContentScheme = 'content://';

/// A document id ('primary:Comics/Sub/A.cbz') from a tree or document
/// reference: the last segment after [marker] ('tree' or 'document').
String? _docId(String uri, String marker) {
  final segments = Uri.parse(uri).pathSegments;
  final i = segments.indexOf(marker);
  return i < 0 || i + 1 >= segments.length ? null : segments[i + 1];
}

class GrantedFolderStore implements LibraryStore {
  @override
  final String root;

  GrantedFolderStore(this.root);

  /// Relative paths as the last listing found them, by id: for documents
  /// whose ids don't hold their path (providers other than the device's
  /// own storage).
  static final Map<String, String> _listed = {};

  String get _rootId => _docId(root, 'tree') ?? root;

  /// The folder's name: 'Comics' for 'primary:Comics'.
  @override
  String displayRoot({required String appStorage}) {
    final id = _rootId;
    final colon = id.indexOf(':');
    final rest = colon < 0 ? id : id.substring(colon + 1);
    return rest.isEmpty ? id : rest;
  }

  @override
  String displayPathOf(String relPath, {required String appStorage}) {
    final root = displayRoot(appStorage: appStorage);
    return relPath.isEmpty ? root : '$root/$relPath';
  }

  @override
  Future<bool> isAvailable() async => await _channel.invokeMethod<bool>('available', {'tree': root}) ?? false;

  @override
  Future<List<StoreEntry>> list() async {
    final raw = await _channel.invokeListMethod<Map>('list', {'tree': root}) ?? const [];
    final entries = [
      for (final e in raw)
        StoreEntry(
          id: e['id'] as String,
          relPath: e['relPath'] as String,
          isDir: e['isDir'] as bool,
          size: e['size'] as int,
          modifiedMs: e['modifiedMs'] as int,
        ),
    ];
    for (final e in entries) {
      _listed[e.id] = e.relPath;
    }
    return entries;
  }

  /// From the document id where it holds the path ('primary:Comics/Sub/A.cbz'
  /// under 'primary:Comics' is 'Sub/A.cbz'), else as last listed, else the
  /// id's last part.
  @override
  String relPathOf(String id) {
    final docId = _docId(id, 'document');
    if (docId == null) return _listed[id] ?? id;
    final prefix = '$_rootId/';
    if (docId.startsWith(prefix)) return docId.substring(prefix.length);
    return _listed[id] ?? p.posix.basename(docId);
  }

  @override
  Future<OpenedComic> open(String id) async {
    final fd = await _channel.invokeMethod<int>('openFd', {'uri': id});
    return OpenedComic(
      FdSourceRef(fd!, fileNameOf(id)),
      () => _channel.invokeMethod<void>('closeFd', {'fd': fd}),
    );
  }

  @override
  Future<int?> sizeOf(String id) async {
    try {
      return await _channel.invokeMethod<int>('size', {'uri': id});
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _channel.invokeMethod<bool>('delete', {'uri': id});
    } on PlatformException {
      // Already gone is fine; anything else is the caller's to report.
      if (await sizeOf(id) != null) rethrow;
    }
  }

  @override
  Future<String> add(File file, String name) async {
    final id = await _channel.invokeMethod<String>('copyIn', {'tree': root, 'path': file.path, 'name': name});
    await file.delete();
    return id!;
  }

  @override
  File? downloadTarget(String name) => null;
}
