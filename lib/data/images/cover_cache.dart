// Cover and thumbnail bytes: memory, disk, then network.
//
// port: api/image_manager.py (ImageManager: data URIs, disk layout
//       <sha256[:2]>/<sha256>, concurrency limit, timeout)
//
// Differences from Python, for large catalogs on phones:
// - Only originals go to disk; cards decode them at display size
//   (Image cacheWidth), so there are no per-size thumbnail files.
// - Requests are reference-counted. When every requester has released a
//   request (its card scrolled away) before it started or finished, it is
//   cancelled.
// - Waiting requests start newest first, so after a fast scroll the covers
//   now on screen load before the ones scrolled past.
// - The memory cache is bounded by bytes (least recently used dropped).
// - A cover the server is still making (HTTP 202 Accepted with Retry-After,
//   as Codex answers until its thumbnail exists) is asked for again after
//   the wait it gives, without holding a download slot meanwhile. Python
//   took the empty 202 as a failure.

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

/// Python ImageManager's download semaphore.
const int kMaxConcurrentImageFetches = 4;

/// Python's default image request timeout.
const Duration kImageTimeout = Duration(seconds: 15);

/// Encoded image bytes kept in memory.
const int kCoverMemoryBudgetBytes = 64 * 1024 * 1024;

/// HTTP 202 Accepted: the server is still making the cover.
const int _httpAccepted = 202;

/// The wait before asking again for a cover still being made, when the
/// server gives none (Codex gives 2 s), and the longest one obeyed.
const Duration kCoverPendingWait = Duration(seconds: 2);
const Duration kCoverPendingMaxWait = Duration(seconds: 30);

/// How often a cover still being made is asked for before giving up.
const int kCoverPendingTries = 10;

const String _dataScheme = 'data:';
const String _base64Marker = ';base64,';
const int _httpOk = 200;

/// Failed cover fetches, so a cover left blank can be told from one never
/// painted. Without the URL: a catalog's may carry its API key.
final Logger _log = Logger('comiccatcher.net.covers');

/// A caller's claim on a cover request; call [release] when no longer needed.
class CoverRequest {
  final Future<Uint8List?> bytes;
  final void Function() _release;
  bool _released = false;

  CoverRequest._(this.bytes, this._release);

  void release() {
    if (_released) return;
    _released = true;
    _release();
  }
}

class _Job {
  final String url;
  final Completer<Uint8List?> completer = Completer();
  final CancelToken token = CancelToken();
  int refs = 0;
  bool started = false;

  /// Answers "still being made" so far, and the wait before asking again.
  int pendingAnswers = 0;
  Timer? retry;
  _Job(this.url);
}

/// A download's outcome: the bytes (null: none), or the wait the server
/// asked for before asking again.
typedef _Fetched = ({Uint8List? bytes, Duration? retryAfter});

class CoverCache {
  final Dio _dio;
  final Directory? diskDir;
  final int memoryBudgetBytes;
  final int maxConcurrent;

  final LinkedHashMap<String, Uint8List> _memory = LinkedHashMap();
  int _memoryBytes = 0;
  final Map<String, _Job> _jobs = {};
  final List<_Job> _waiting = []; // newest last
  int _running = 0;

  /// Covers requested and not yet loaded (Python feed_browser's "covers"
  /// busy source: _pending_covers). A cover released before it loads stops
  /// counting. Told in a microtask, once per batch: cards request covers
  /// as they build, and a listener above them (the catalog's loading bar)
  /// told mid-build left the release build's semantics stale, and the top
  /// bar blank until a resize.
  final ValueNotifier<int> pending = ValueNotifier(0);
  bool _pendingScheduled = false;

  void _countPending() {
    if (_pendingScheduled) return;
    _pendingScheduled = true;
    scheduleMicrotask(() {
      _pendingScheduled = false;
      pending.value = _jobs.length;
    });
  }

  CoverCache(
    this._dio, {
    this.diskDir,
    this.memoryBudgetBytes = kCoverMemoryBudgetBytes,
    this.maxConcurrent = kMaxConcurrentImageFetches,
  });

  /// Bytes already in memory, without any I/O (for synchronous first paint).
  Uint8List? peek(String url) {
    final b = _memory.remove(url);
    if (b != null) _memory[url] = b;
    return b;
  }

  /// Requests the image at [url]. Resolves to null if it cannot be loaded
  /// or the request was cancelled.
  CoverRequest request(String url) {
    final hit = peek(url);
    if (hit != null) return CoverRequest._(Future.value(hit), () {});

    final job = _jobs.putIfAbsent(url, () {
      final j = _Job(url);
      _waiting.add(j);
      return j;
    });
    job.refs++;
    _countPending();
    _pump();
    return CoverRequest._(job.completer.future, () => _releaseJob(job));
  }

  void _releaseJob(_Job job) {
    job.refs--;
    if (job.refs > 0 || job.completer.isCompleted) return;
    _jobs.remove(job.url);
    _countPending();
    if (job.retry != null) {
      // Waiting to ask again: no download to cancel.
      job.retry!.cancel();
      job.retry = null;
      job.completer.complete(null);
    } else if (!job.started) {
      _waiting.remove(job);
      job.completer.complete(null);
    } else {
      job.token.cancel();
    }
  }

  void _pump() {
    while (_running < maxConcurrent && _waiting.isNotEmpty) {
      final job = _waiting.removeLast(); // newest first
      job.started = true;
      _running++;
      _load(job.url, job.token).then((fetched) {
        if (job.completer.isCompleted) return;
        final wait = fetched.retryAfter;
        if (wait != null && job.refs <= 0) {
          // Released while asking: nobody to ask again for.
          job.completer.complete(null);
          return;
        }
        if (wait != null && ++job.pendingAnswers < kCoverPendingTries) {
          _askAgain(job, wait);
          return;
        }
        if (wait != null) _log.warning('Cover still being made after $kCoverPendingTries tries; given up');
        final bytes = fetched.bytes;
        if (bytes != null) _remember(job.url, bytes);
        job.completer.complete(bytes);
      }, onError: (Object _) {
        if (!job.completer.isCompleted) job.completer.complete(null);
      }).whenComplete(() {
        _running--;
        // A job waiting to ask again stays, still pending.
        if (job.completer.isCompleted && identical(_jobs[job.url], job)) _jobs.remove(job.url);
        _countPending();
        _pump();
      });
    }
  }

  /// Queues [job] again after [wait], its slot free meanwhile.
  void _askAgain(_Job job, Duration wait) {
    _log.fine('Cover still being made; asking again in ${wait.inSeconds} s');
    job.retry = Timer(wait, () {
      job.retry = null;
      if (job.completer.isCompleted) return;
      job.started = false;
      _waiting.add(job);
      _pump();
    });
  }

  void _remember(String url, Uint8List bytes) {
    final old = _memory.remove(url);
    if (old != null) _memoryBytes -= old.length;
    _memory[url] = bytes;
    _memoryBytes += bytes.length;
    while (_memoryBytes > memoryBudgetBytes && _memory.length > 1) {
      final oldest = _memory.keys.first;
      _memoryBytes -= _memory.remove(oldest)!.length;
    }
  }

  Future<_Fetched> _load(String url, CancelToken token) async {
    if (url.startsWith(_dataScheme)) return (bytes: decodeDataUri(url), retryAfter: null);

    final file = diskDir == null ? null : diskFileFor(diskDir!, url);
    if (file != null && await file.exists()) {
      try {
        return (bytes: await file.readAsBytes(), retryAfter: null);
      } on FileSystemException {
        // Unreadable cache entry: fetch again.
      }
    }

    final Response<List<int>> resp;
    try {
      resp = await _dio.get<List<int>>(
        url,
        cancelToken: token,
        options: Options(responseType: ResponseType.bytes, receiveTimeout: kImageTimeout, sendTimeout: kImageTimeout),
      );
    } on DioException catch (e) {
      if (e.type != DioExceptionType.cancel) {
        _log.warning('Cover fetch failed: ${e.type.name}${e.response == null ? '' : ' (HTTP ${e.response!.statusCode})'}');
      }
      return (bytes: null, retryAfter: null);
    }
    if (resp.statusCode == _httpAccepted) {
      return (bytes: null, retryAfter: coverRetryAfter(resp.headers.value(HttpHeaders.retryAfterHeader)));
    }
    if (resp.statusCode != _httpOk || resp.data == null) {
      _log.warning('Cover fetch failed: HTTP ${resp.statusCode}${resp.data == null ? ', no data' : ''}');
      return (bytes: null, retryAfter: null);
    }
    final bytes = Uint8List.fromList(resp.data!);
    if (file != null) await writeFileAtomically(file, bytes);
    return (bytes: bytes, retryAfter: null);
  }

  /// Keeps [bytes] already fetched for [url] (memory and disk), so a later
  /// request does not download them again.
  Future<void> store(String url, Uint8List bytes) async {
    _remember(url, bytes);
    if (diskDir != null && !url.startsWith(_dataScheme)) await writeFileAtomically(diskFileFor(diskDir!, url), bytes);
  }

  /// Number of requests currently downloading (for tests and diagnostics).
  int get running => _running;

  /// Number of requests waiting for a download slot.
  int get waiting => _waiting.length;

  void clearMemory() {
    _memory.clear();
    _memoryBytes = 0;
  }
}

/// Disk location for [url]: `<dir>/<sha256[:2]>/<sha256>`, as in Python.
/// Writes [bytes] to [file] through a temporary file, so a reader never
/// sees half of it. A file that cannot be written is not an error for the
/// caller (a cache).
Future<void> writeFileAtomically(File file, Uint8List bytes) async {
  try {
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.part');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(file.path);
  } on FileSystemException {
    // A cache that cannot be written is not an error for the caller.
  }
}

File diskFileFor(Directory dir, String url) {
  final hash = sha256.convert(utf8.encode(url)).toString();
  return File('${dir.path}/${hash.substring(0, 2)}/$hash');
}

/// Bytes of a base64 `data:` URI, or null if it is not one.
Uint8List? decodeDataUri(String url) {
  final i = url.indexOf(_base64Marker);
  if (!url.startsWith(_dataScheme) || i < 0) return null;
  try {
    return base64.decode(url.substring(i + _base64Marker.length));
  } on FormatException {
    return null;
  }
}

/// The wait a Retry-After header asks for: its seconds, at most
/// [kCoverPendingMaxWait]; [kCoverPendingWait] when absent or a date.
Duration coverRetryAfter(String? header) {
  final seconds = int.tryParse(header?.trim() ?? '');
  if (seconds == null) return kCoverPendingWait;
  return Duration(seconds: seconds.clamp(0, kCoverPendingMaxWait.inSeconds));
}
