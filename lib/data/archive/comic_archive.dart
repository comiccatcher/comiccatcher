// Reading pages out of local comic archives (CBZ, CBR, CB7, CBT).
//
// port: ui/local_archive.py (list_archive_pages, read_archive_entry_bytes)
// Backend: koni_archive (pure Dart; see PORT_SPEC §10 Q1). The rest of the
// app sees only [ComicArchive], so a native backend can replace it later.
//
// Decoding is CPU-bound and can take seconds (a solid CB7 is decoded whole
// before its first page), so each open archive lives in its own isolate.
// Requests are served one at a time: pages the reader is waiting for go to
// the front of the queue, read-ahead goes to the back.

import 'dart:async';
import 'dart:collection';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:koni_archive/io.dart' as koni;

import '../../core/archive/page_order.dart';

import '../library/library_store.dart';
import 'pdf_archive.dart';

class ComicArchiveException implements Exception {
  final String message;
  const ComicArchiveException(this.message);
  @override
  String toString() => message;
}

abstract interface class ComicArchive {
  /// The comic's file name (for messages).
  String get name;

  /// Page entry names in reading order.
  List<String> get pages;

  /// Every file entry, in archive order (for ComicInfo.xml and the like).
  List<String> get entryNames;

  /// Bytes of page [index]. [prefetch] requests wait behind ones the
  /// reader needs now.
  Future<Uint8List> page(int index, {bool prefetch = false});

  /// Bytes of entry [name], or null if there is no such entry.
  Future<Uint8List?> entry(String name, {bool prefetch = false});

  Future<void> close();
}

/// Opens the archive at [path] in a background isolate.
Future<ComicArchive> openComicArchive(String path) => openComicArchiveFrom(PathSourceRef(path));

/// Opens the archive [ref] reaches in a background isolate (a PDF through
/// pdfrx); [release] runs once it is closed (or fails to open).
Future<ComicArchive> openComicArchiveFrom(ComicSourceRef ref, {Future<void> Function()? release}) async {
  if (isPdfName(ref.name)) return openPdfArchive(ref, release: release);
  try {
    return await _IsolateComicArchive.open(ref, release ?? () async {});
  } catch (_) {
    await release?.call();
    rethrow;
  }
}

// ---- Main-isolate side -------------------------------------------------

class _Request {
  final String name;
  final Completer<Uint8List?> done = Completer();
  _Request(this.name);
}

class _IsolateComicArchive implements ComicArchive {
  @override
  final String name;
  final Future<void> Function() _release;
  @override
  final List<String> entryNames;
  @override
  final List<String> pages;

  final Isolate _isolate;
  final SendPort _toWorker;
  final ReceivePort _fromWorker;
  final ReceivePort _exitPort;

  /// Waiting requests, next first; plus all live requests by name (so a
  /// page asked for twice is read once).
  final Queue<_Request> _queue = Queue();
  final Map<String, _Request> _byName = {};
  _Request? _current;
  bool _closed = false;

  _IsolateComicArchive._(this.name, this._release, this.entryNames, this._isolate, this._toWorker, this._fromWorker, this._exitPort)
      : pages = comicPageNames(entryNames) {
    _fromWorker.listen(_onMessage);
    _exitPort.listen((_) => _failAll('The archive reader stopped unexpectedly.'));
  }

  static Future<ComicArchive> open(ComicSourceRef ref, Future<void> Function() release) async {
    final fromWorker = ReceivePort();
    final exitPort = ReceivePort();
    final errors = ReceivePort();
    final isolate = await Isolate.spawn(_workerMain, (fromWorker.sendPort, ref),
        onExit: exitPort.sendPort, onError: errors.sendPort, debugName: 'archive');
    final first = Completer<Object?>();
    final sub = fromWorker.listen(first.complete);
    final errSub = errors.listen((e) {
      if (!first.isCompleted) first.complete(('error', '${(e as List).first}'));
    });
    final reply = await first.future;
    await sub.cancel();
    await errSub.cancel();
    errors.close();
    switch (reply) {
      case ('ready', SendPort port, List<String> names):
        // A fresh port: the first listener is gone.
        final messages = ReceivePort();
        port.send(('port', messages.sendPort));
        fromWorker.close();
        return _IsolateComicArchive._(ref.name, release, names, isolate, port, messages, exitPort);
      case ('error', String message):
        fromWorker.close();
        exitPort.close();
        isolate.kill();
        throw ComicArchiveException(message);
      default:
        fromWorker.close();
        exitPort.close();
        isolate.kill();
        throw const ComicArchiveException('The archive reader failed to start.');
    }
  }

  @override
  Future<Uint8List> page(int index, {bool prefetch = false}) async {
    if (index < 0 || index >= pages.length) {
      throw RangeError.range(index, 0, pages.length - 1, 'index');
    }
    final bytes = await entry(pages[index], prefetch: prefetch);
    if (bytes == null) throw ComicArchiveException('Page ${pages[index]} is missing from $name');
    return bytes;
  }

  @override
  Future<Uint8List?> entry(String name, {bool prefetch = false}) {
    if (_closed) return Future.error(const ComicArchiveException('The archive is closed.'));
    var req = _byName[name];
    if (req == null) {
      req = _Request(name);
      _byName[name] = req;
      prefetch ? _queue.addLast(req) : _queue.addFirst(req);
    } else if (!prefetch && _queue.remove(req)) {
      _queue.addFirst(req); // now needed: jump ahead of read-ahead
    }
    _pump();
    return req.done.future;
  }

  void _pump() {
    if (_current != null || _queue.isEmpty || _closed) return;
    final req = _current = _queue.removeFirst();
    _toWorker.send(('read', req.name));
  }

  void _onMessage(Object? msg) {
    final req = _current;
    if (req == null) return;
    _current = null;
    _byName.remove(req.name);
    switch (msg) {
      case ('bytes', TransferableTypedData data):
        req.done.complete(data.materialize().asUint8List());
      case ('missing',):
        req.done.complete(null);
      case ('fail', String message):
        req.done.completeError(ComicArchiveException(message));
    }
    _pump();
  }

  void _failAll(String message) {
    if (_closed) return;
    _closed = true;
    final err = ComicArchiveException(message);
    for (final r in [?_current, ..._queue]) {
      if (!r.done.isCompleted) r.done.completeError(err);
    }
    _current = null;
    _queue.clear();
    _byName.clear();
    _fromWorker.close();
    _exitPort.close();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _toWorker.send(('close',));
    _failAll('The archive is closed.');
    // The worker exits after closing its file; kill it if it is stuck in a
    // long decode.
    _isolate.kill(priority: Isolate.beforeNextEvent);
    await _release();
  }
}

// ---- Worker isolate ----------------------------------------------------

Future<void> _workerMain((SendPort, ComicSourceRef) args) async {
  final (toMain, ref) = args;
  final koni.Archive archive;
  koni.ByteSource? source;
  try {
    source = await ref.open();
    archive = await koni.Archive.open(source);
  } catch (e) {
    await source?.close();
    toMain.send(('error', _describe(e, ref.name)));
    return;
  }
  final inbox = ReceivePort();
  final files = {for (final e in archive.files) e.path: e};
  toMain.send(('ready', inbox.sendPort, [for (final e in archive.files) e.path]));

  late SendPort replies;
  await for (final msg in inbox) {
    switch (msg) {
      case ('port', SendPort p):
        replies = p;
      case ('read', String name):
        final e = files[name];
        if (e == null) {
          replies.send(('missing',));
          continue;
        }
        try {
          final bytes = await archive.readBytes(e);
          replies.send(('bytes', TransferableTypedData.fromList([bytes])));
        } catch (err) {
          replies.send(('fail', 'Could not read $name: $err'));
        }
      case ('close',):
        await archive.close();
        inbox.close();
    }
  }
}

String _describe(Object e, String name) {
  final text = e.toString();
  if (text.contains('UnsupportedFormat')) return '$name is not a comic archive this app can read.';
  return 'Could not open $name: $text';
}
