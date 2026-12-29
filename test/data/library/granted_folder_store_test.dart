import 'dart:ffi';
import 'dart:io';

import 'package:comiccatcher_flutter/data/library/granted_folder_store.dart';
import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/data/local/comicbox.dart';
import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _tree = 'content://com.android.externalstorage.documents/tree/primary%3AComics';
String _doc(String docId) => '$_tree/document/${Uri.encodeComponent(docId)}';

final _libc = DynamicLibrary.process();
final _open = _libc.lookupFunction<Int32 Function(Pointer<Utf8>, Int32), int Function(Pointer<Utf8>, int)>('open');
final _close = _libc.lookupFunction<Int32 Function(Int32), int Function(int)>('close');

/// [path] opened read-only by libc, as Android hands out a document.
int _openFd(String path) {
  final c = path.toNativeUtf8();
  try {
    return _open(c, 0);
  } finally {
    malloc.free(c);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];
  Object? Function(MethodCall call) reply = (_) => null;

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('comiccatcher/library'), (call) async {
      calls.add(call);
      return reply(call);
    });
  });
  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('comiccatcher/library'), null));

  test('the library setting picks the store: a content:// tree is a granted folder', () {
    expect(libraryStoreFor(_tree), isA<GrantedFolderStore>());
    expect(libraryStoreFor('/home/me/Comics'), isA<DirectoryStore>());
  });

  test('names: the folder by its name; comics by their path inside it', () {
    final store = GrantedFolderStore(_tree);
    expect(store.displayRoot(appStorage: 'App storage'), 'Comics');
    expect(store.displayPathOf('', appStorage: 'App storage'), 'Comics');
    expect(store.displayPathOf('Sub/Deeper', appStorage: 'App storage'), 'Comics/Sub/Deeper');
    final id = _doc('primary:Comics/Sub/A Book #1.cbz');
    expect(store.relPathOf(id), 'Sub/A Book #1.cbz');
    expect(store.fileNameOf(id), 'A Book #1.cbz');
    expect(store.stemOf(id), 'A Book #1');
    expect(store.displayPathOfComic(id, appStorage: 'App storage'), 'Comics/Sub/A Book #1.cbz');
  });

  test('list: entries as the native side gives them; an opaque id then has its listed path', () async {
    final opaque = '$_tree/document/msf%3A42';
    reply = (call) => [
          {'id': _doc('primary:Comics/Sub'), 'relPath': 'Sub', 'isDir': true, 'size': 0, 'modifiedMs': 0},
          {'id': opaque, 'relPath': 'Sub/B.cbz', 'isDir': false, 'size': 356, 'modifiedMs': 1700},
        ];
    final store = GrantedFolderStore(_tree);
    final entries = await store.list();
    expect(calls.single.method, 'list');
    expect(calls.single.arguments, {'tree': _tree});
    expect([for (final e in entries) (e.relPath, e.isDir, e.size, e.modifiedMs)],
        [('Sub', true, 0, 0), ('Sub/B.cbz', false, 356, 1700)]);
    expect(store.relPathOf(opaque), 'Sub/B.cbz');
  });

  test('add: the download copied in natively, then removed here', () async {
    final dir = Directory.systemTemp.createTempSync('cc_granted');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'x.cbz'))..writeAsBytesSync([1]);
    reply = (call) => _doc('primary:Comics/x.cbz');
    final id = await GrantedFolderStore(_tree).add(file, 'x.cbz');
    expect(id, _doc('primary:Comics/x.cbz'));
    expect(calls.single.arguments, {'tree': _tree, 'path': file.path, 'name': 'x.cbz'});
    expect(file.existsSync(), isFalse);
    expect(GrantedFolderStore(_tree).downloadTarget('x.cbz'), isNull, reason: 'downloads go elsewhere first');
  });

  test('delete: a comic already gone is fine; one that stays is an error', () async {
    final store = GrantedFolderStore(_tree);
    final id = _doc('primary:Comics/A.cbz');
    reply = (call) => switch (call.method) {
          'delete' => throw PlatformException(code: 'io'),
          'size' => throw PlatformException(code: 'io'),
          _ => null,
        };
    await store.delete(id);
    reply = (call) => switch (call.method) {
          'delete' => throw PlatformException(code: 'io'),
          'size' => 10,
          _ => null,
        };
    expect(store.delete(id), throwsA(isA<PlatformException>()));
  });

  test('open: the comic read through its handle, by its name; released when done', () async {
    final fixture = File('test/fixtures/archives/rar5.cbr').absolute.path;
    final fd = _openFd(fixture);
    expect(fd, greaterThanOrEqualTo(0));
    reply = (call) => switch (call.method) {
          'openFd' => fd,
          'closeFd' => _close(call.arguments['fd'] as int),
          _ => null,
        };
    final store = GrantedFolderStore(_tree);
    final opened = await store.open(_doc('primary:Comics/Sub/Fixture.cbr'));
    expect(opened.ref, isA<FdSourceRef>());
    expect(opened.ref.name, 'Fixture.cbr');
    // Read in a worker isolate, as the scanner and reader do.
    final readout = await readComic(opened.ref, release: opened.release);
    expect(readout.pageCount, greaterThan(0));
    expect(readout.cover, isNotEmpty);
    expect(readout.comicInfoXml, contains('<Title>Fixture</Title>'));
    expect([for (final c in calls) c.method], ['openFd', 'closeFd']);
  });
}
