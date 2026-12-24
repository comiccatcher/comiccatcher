import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import '../../utils/logger.dart';
import '../library/library_store.dart';
import '../local/database.dart';

final _logger = getLogger('net');

// Named constants to avoid hardcoded string/integer literals
const int kFilenameMax = 180;
const int kMaxUnquoteRounds = 3;

const String kStatusPending = 'Pending';
const String kStatusDownloading = 'Downloading';
const String kStatusCompleted = 'Completed';
const String kStatusFailed = 'Failed';
const String kStatusCancelled = 'Cancelled';

String _iterativeUnquotePlus(String s) {
  var out = s;
  for (var i = 0; i < kMaxUnquoteRounds; i++) {
    try {
      final decoded = Uri.decodeQueryComponent(out);
      if (decoded == out) break;
      out = decoded;
    } catch (_) {
      break;
    }
  }
  return out;
}

String _stripQuotes(String input) {
  var s = input.trim();
  if (s.startsWith('"') && s.endsWith('"')) {
    s = s.substring(1, s.length - 1);
  } else if (s.startsWith("'") && s.endsWith("'")) {
    s = s.substring(1, s.length - 1);
  }
  return s;
}

String? _filenameFromContentDisposition(String cd) {
  if (cd.isEmpty) return null;

  // RFC 5987 filename*
  var match = RegExp(r"filename\*\s*=\s*([^;]+)", caseSensitive: false).firstMatch(cd);
  if (match != null) {
    var raw = _stripQuotes(match.group(1)!);
    if (raw.contains("''")) {
      final parts = raw.split("''");
      if (parts.length > 1) {
        return _iterativeUnquotePlus(parts.sublist(1).join("''"));
      }
    }
    return _iterativeUnquotePlus(raw);
  }

  // filename
  match = RegExp(r"filename\s*=\s*([^;]+)", caseSensitive: false).firstMatch(cd);
  if (match != null) {
    var raw = _stripQuotes(match.group(1)!);
    return _iterativeUnquotePlus(raw);
  }
  return null;
}

String? _filenameFromUrl(String url) {
  try {
    final uri = Uri.parse(url);
    final segments = uri.pathSegments;
    if (segments.isEmpty) return null;
    final leaf = segments.last;
    if (leaf.isEmpty) return null;
    return _iterativeUnquotePlus(leaf);
  } catch (_) {
    return null;
  }
}

String _sanitizeFilename(String name, String? mimeType) {
  var cleanedName = name.isEmpty ? 'download' : name;

  final stem = p.basenameWithoutExtension(cleanedName);
  cleanedName = stem.replaceAll(RegExp(r'\s+'), ' ').trim();

  // Allow only alphanumeric and " ._-#()[]"
  final allowedRegex = RegExp(r'[^a-zA-Z0-9 ._\-#()\[\]]');
  cleanedName = cleanedName.replaceAll(allowedRegex, '').trim();
  if (cleanedName.isEmpty || cleanedName == '.') {
    cleanedName = 'download';
  }

  const mimeMap = {
    'application/vnd.comicbook+zip': '.cbz',
    'application/x-cbz': '.cbz',
    'application/zip': '.cbz',
    'application/vnd.comicbook-rar': '.cbr',
    'application/x-cbr': '.cbr',
    'application/x-rar': '.cbr',
    'application/x-rar-compressed': '.cbr',
    'application/x-cb7': '.cb7',
    'application/x-7z-compressed': '.cb7',
    'application/x-cbt': '.cbt',
    'application/x-tar': '.cbt',
    'application/pdf': '.pdf',
    'application/epub+zip': '.epub',
  };

  var ext = '.cbz';
  if (mimeType != null) {
    final cleanMime = mimeType.split(';').first.trim().toLowerCase();
    ext = mimeMap[cleanMime] ?? '.cbz';
  }

  var finalName = cleanedName.toLowerCase().endsWith(ext) 
      ? cleanedName 
      : '$cleanedName$ext';

  if (finalName.length > kFilenameMax) {
    finalName = finalName.substring(0, kFilenameMax - ext.length) + ext;
  }

  return finalName;
}

String _simpleHash(String input) {
  var hash = 0;
  for (var i = 0; i < input.length; i++) {
    hash = 31 * hash + input.codeUnitAt(i);
  }
  return hash.abs().toString();
}

/// Python _update_download_badge (set_source_url): each completed
/// download's comic linked to the URL it came from.
Future<void> recordDownloadSources(AppDatabase db, Iterable<DownloadTask> tasks) async {
  for (final t in tasks) {
    final path = t.filePath;
    if (t.status == kStatusCompleted && path != null) await db.setSourceUrl(path, t.url);
  }
}

class DownloadTask {
  final String bookId;
  final String title;
  final String url;
  double progress;
  String status;
  String? error;
  String? filePath;
  CancelToken? cancelToken;
  final Map<String, String>? headers;

  DownloadTask({
    required this.bookId,
    required this.title,
    required this.url,
    this.progress = 0.0,
    this.status = kStatusPending,
    this.error,
    this.filePath,
    this.cancelToken,
    this.headers,
  });
}

/// The staging folder's name, in the system temp folder.
const String kDownloadStagingFolder = 'comiccatcher-downloads';

class DownloadManager {
  final Dio _dio;
  /// Where downloads go: the library.
  late LibraryStore _store;

  /// Where a download is written first when the library isn't a plain
  /// folder (then copied in).
  Directory get _staging => Directory(p.join(Directory.systemTemp.path, kDownloadStagingFolder));
  
  final Map<String, DownloadTask> tasks = {};
  final List<DownloadTask> _queue = [];
  bool _isWorkerRunning = false;
  
  void Function(String filePath)? onDownloadCompleted;
  
  final List<void Function()> _listeners = [];
  
  DownloadManager({Dio? dio, String? downloadDirectory}) : _dio = dio ?? Dio() {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          _logger.fine('-> ${options.method} ${options.uri}');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          _logger.fine('<- ${response.statusCode} ${response.requestOptions.uri}');
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          _logger.severe('<- ${e.response?.statusCode} Error ${e.requestOptions.uri}: ${e.message}');
          return handler.next(e);
        },
      ),
    );
    if (downloadDirectory != null) {
      _store = libraryStoreFor(downloadDirectory);
    } else {
      if (Platform.isAndroid || Platform.isIOS) {
        _store = libraryStoreFor(p.join(Directory.systemTemp.path, 'ComicCatcher'));
      } else {
        final homeDir = Platform.isWindows 
            ? Platform.environment['USERPROFILE'] 
            : Platform.environment['HOME'];
        _store = libraryStoreFor(p.join(homeDir ?? '', 'ComicCatcher'));
      }
    }
  }

  void setDownloadDir(String path) {
    _store = libraryStoreFor(path);
  }

  /// A free file for [name]: in the library when it is a plain folder,
  /// else in the staging folder.
  File _targetFor(String name) {
    final inPlace = _store.downloadTarget(name);
    if (inPlace != null) return inPlace;
    _staging.createSync(recursive: true);
    return freeFileIn(_staging, name);
  }
  
  void addListener(void Function() listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }
  
  void removeListener(void Function() listener) {
    _listeners.remove(listener);
  }
  
  void _notify() {
    for (final l in _listeners) {
      try { l(); } catch (_) {}
    }
  }
  
  Future<void> startDownload(String bookId, String title, String url, [Map<String, String>? headers]) async {
    var id = bookId;
    if (id.isEmpty) {
      id = _simpleHash(url);
    }
    
    if (tasks.containsKey(id)) {
      final status = tasks[id]!.status;
      if (status == kStatusCompleted || status == kStatusDownloading || status == kStatusPending) {
        return;
      }
    }
    
    final task = DownloadTask(bookId: id, title: title, url: url, headers: headers);
    task.status = kStatusPending;
    tasks[id] = task;
    _queue.add(task);
    _notify();
    
    _startWorker();
  }
  
  void cancelDownload(String bookId) {
    if (tasks.containsKey(bookId)) {
      final task = tasks[bookId]!;
      if (task.status == kStatusDownloading) {
        task.cancelToken?.cancel('Cancelled by user');
      }
      task.status = kStatusCancelled;
      _notify();
    }
  }

  void clearCompleted() {
    tasks.removeWhere((id, task) =>
        task.status == kStatusCompleted ||
        task.status == kStatusFailed ||
        task.status == kStatusCancelled);
    _notify();
  }

  void removeTask(String bookId) {
    tasks.remove(bookId);
    _notify();
  }
  
  void _startWorker() async {
    if (_isWorkerRunning) return;
    _isWorkerRunning = true;
    
    while (_queue.isNotEmpty) {
      final task = _queue.removeAt(0);
      if (task.status == kStatusCancelled) continue;
      
      try {
        await _downloadTask(task);
      } catch (e, stack) {
        _logger.severe('Unhandled error in worker queue for task ${task.bookId}: $e', e, stack);
      }
    }
    
    _isWorkerRunning = false;
  }
  
  Future<void> _downloadTask(DownloadTask task) async {
    _logger.fine('Starting download: ${task.title} from ${task.url}');
    task.status = kStatusDownloading;
    task.cancelToken = CancelToken();
    _notify();
    
    var sanitizedName = _sanitizeFilename(task.title, null);
    var targetFile = _targetFor(sanitizedName);
    task.filePath = targetFile.path;
    
    try {
      final response = await _dio.get<ResponseBody>(
        task.url,
        cancelToken: task.cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: task.headers,
        ),
      );
      
      final headers = response.headers;
      final cd = headers.value('content-disposition') ?? '';
      final mime = headers.value('content-type');
      
      final suggested = _filenameFromContentDisposition(cd) ??
          _filenameFromUrl(task.url) ??
          task.title;
          
      sanitizedName = _sanitizeFilename(suggested, mime);
      targetFile = _targetFor(sanitizedName);
      task.filePath = targetFile.path;
      _notify();
      
      final contentLengthStr = headers.value('content-length') ?? '0';
      final totalBytes = int.tryParse(contentLengthStr) ?? 0;
      var downloadedBytes = 0;
      var lastNotifyTime = DateTime.now();
      
      final sink = targetFile.openWrite();
      final stream = response.data!.stream;
      
      await for (final chunk in stream) {
        if (task.status == kStatusCancelled) {
          await sink.close();
          throw DioException(
            requestOptions: RequestOptions(path: task.url),
            type: DioExceptionType.cancel,
          );
        }
        sink.add(chunk);
        downloadedBytes += chunk.length;
        
        final now = DateTime.now();
        if (now.difference(lastNotifyTime).inMilliseconds > 100) {
          if (totalBytes > 0) {
            task.progress = downloadedBytes / totalBytes;
          } else {
            task.progress = -1.0;
          }
          _notify();
          lastNotifyTime = now;
        }
      }
      
      await sink.close();
      // Written to the staging folder: into the library now.
      if (p.isWithin(_staging.path, targetFile.path)) {
        task.filePath = await _store.add(targetFile, sanitizedName);
      }
      task.status = kStatusCompleted;
      task.progress = 1.0;
      _logger.fine('Completed download: ${task.title} to ${task.filePath}');
      if (task.filePath != null) {
        onDownloadCompleted?.call(task.filePath!);
      }
    } catch (e, stack) {
      if (task.status == kStatusCancelled || (e is DioException && e.type == DioExceptionType.cancel)) {
        _logger.fine('Cancelled download: ${task.title}');
        task.status = kStatusCancelled;
      } else {
        _logger.severe('Download failed: ${task.title} from ${task.url} - $e', e, stack);
        task.status = kStatusFailed;
        task.error = e.toString();
      }
      
      // Delete partially downloaded file
      if (task.filePath != null) {
        final f = File(task.filePath!);
        if (f.existsSync()) {
          try { f.deleteSync(); } catch (_) {}
        }
      }
    }
    
    _notify();
  }
}
