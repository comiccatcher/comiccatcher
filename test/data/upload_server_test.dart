// The TV's Add Comics page server, over the loopback address: files PUT
// from the page go into a temporary library folder. Made-up file contents.
import 'dart:convert';
import 'dart:io';

import 'package:comiccatcher_flutter/data/library/library_store.dart';
import 'package:comiccatcher_flutter/data/setup/upload_server.dart';
import 'package:comiccatcher_flutter/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final en = AppLocalizationsEn();

late Directory library, staging;
late UploadServer server;
final HttpClient client = HttpClient();

String _url(String path) => 'http://127.0.0.1:${server.port}$path';

Future<(int, String)> _get(String path) async {
  final res = await (await client.getUrl(Uri.parse(_url(path)))).close();
  return (res.statusCode, await res.transform(utf8.decoder).join());
}

/// PUTs [bytes] as the file [name], as the page does.
Future<(int, String)> _put(String name, List<int> bytes, {String? code}) async {
  final req = await client.putUrl(Uri.parse(_url('/${code ?? server.code}/$kUploadPath?name=${Uri.encodeQueryComponent(name)}')));
  req.add(bytes);
  final res = await req.close();
  return (res.statusCode, await res.transform(utf8.decoder).join());
}

List<String> _libraryFiles() => [for (final f in library.listSync()) p.basename(f.path)]..sort();

void main() {
  setUp(() async {
    final root = Directory.systemTemp.createTempSync('cc_upload');
    library = Directory(p.join(root.path, 'Library'))..createSync();
    staging = Directory(p.join(root.path, 'staging'));
    server = UploadServer(store: () => libraryStoreFor(library.path), staging: staging);
    server.l10n = en;
    await server.start(bind: InternetAddress.loopbackIPv4, port: 0);
  });
  tearDown(() async {
    await server.stop();
    library.parent.deleteSync(recursive: true);
  });

  test('the page: a file chooser for comics and its script, at the code only', () async {
    final (status, body) = await _get('/${server.code}/');
    expect(status, HttpStatus.ok);
    expect(body, contains('type="file" multiple accept=".cb7,.cbr,.cbt,.cbz,.pdf"'));
    expect(body, contains('<script>'));
    expect(body, contains('/${server.code}/$kUploadPath?name='));
    expect((await _get('/wrongcode/')).$1, HttpStatus.notFound);
  });

  test('a comic sent goes into the library, said by its name there; the staging folder left empty', () async {
    final uploads = <Upload>[];
    server.uploads.listen(uploads.add);
    final bytes = List.generate(300000, (i) => i % 251); // more than one chunk
    final (status, said) = await _put('Lantern Bay #1.cbz', bytes);
    expect(status, HttpStatus.ok);
    expect(said, en.uploadPageAdded('Lantern Bay #1.cbz'));
    expect(_libraryFiles(), ['Lantern Bay #1.cbz']);
    expect(File(p.join(library.path, 'Lantern Bay #1.cbz')).readAsBytesSync(), bytes);
    await pumpEventQueue();
    expect(uploads.map((u) => (u.name, u.savedAs)), [('Lantern Bay #1.cbz', 'Lantern Bay #1.cbz')]);
    expect(staging.listSync(), isEmpty);
  });

  test('a name taken: kept both, the new one as "Name (2)"', () async {
    await _put('Harbor.cbr', [1, 2, 3]);
    final (status, said) = await _put('Harbor.cbr', [4, 5, 6]);
    expect(status, HttpStatus.ok);
    expect(said, en.uploadPageAdded('Harbor (2).cbr'));
    expect(_libraryFiles(), ['Harbor (2).cbr', 'Harbor.cbr']);
    expect(File(p.join(library.path, 'Harbor.cbr')).readAsBytesSync(), [1, 2, 3], reason: 'the first one untouched');
  });

  test('not a comic: refused, nothing written', () async {
    final (status, said) = await _put('notes.txt', utf8.encode('made up'));
    expect(status, HttpStatus.unsupportedMediaType);
    expect(said, en.uploadPageNotComic('notes.txt'));
    expect(_libraryFiles(), isEmpty);
  });

  test("a name with folders in it: only its file name, in the library's top", () async {
    final (status, _) = await _put('../../Elsewhere/Bay #2.pdf', [7]);
    expect(status, HttpStatus.ok);
    expect(_libraryFiles(), ['Bay #2.pdf']);
    expect(Directory(p.join(library.parent.path, 'Elsewhere')).existsSync(), isFalse);
  });

  test('the wrong code: not found, nothing written', () async {
    final (status, _) = await _put('Lantern Bay #1.cbz', [1], code: 'wrongcode');
    expect(status, HttpStatus.notFound);
    expect(_libraryFiles(), isEmpty);
  });

  test('the port asked for when free; another program on it: a free one', () async {
    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final free = probe.port;
    await probe.close();
    final first = UploadServer(store: () => libraryStoreFor(library.path), staging: staging);
    await first.start(bind: InternetAddress.loopbackIPv4, port: free);
    expect(first.port, free);
    final second = UploadServer(store: () => libraryStoreFor(library.path), staging: staging);
    await second.start(bind: InternetAddress.loopbackIPv4, port: free);
    expect(second.port, isNot(free));
    await first.stop();
    await second.stop();
  });

  test("a granted folder's comic: named by its document's name", () {
    expect(savedName('content://com.android.externalstorage.documents/tree/primary%3AComics/document/primary%3AComics%2FBay%20(2).cbz'),
        'Bay (2).cbz');
    expect(savedName(p.join('home', 'Comics', 'Bay.cbz')), 'Bay.cbz');
  });
}
