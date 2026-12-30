// TV mode's adding comics from another device: a page the app serves while
// the TV's screen for it is open (as catalog setup's, page_server.dart). A
// phone or computer on the same network opens it (the address and a QR
// code on the TV), chooses comic files and sends them; each is PUT to the
// app, which puts it in the library as a finished download is (a name
// taken: 'Name (2).cbz'). Comic files only. Not asked on the TV: adding a
// file changes nothing already there, and the page needs the session's
// code.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../library/library_store.dart';
import '../local/library_scanner.dart' show kComicExtensions;
import 'page_server.dart';

/// The upload's path, after the code; the file's name is its `name`
/// query parameter.
const String kUploadPath = 'upload';

/// The folder (in the system's temporary one) an upload is written to
/// before it goes into the library.
const String kUploadStagingFolder = 'ComicCatcher uploads';

/// A file sent from the page: [name] as it was sent, [savedAs] its name in
/// the library.
class Upload {
  final String name;
  final String savedAs;
  const Upload(this.name, this.savedAs);
}

/// The server, for one session of the TV's Add Comics screen.
class UploadServer extends PageServer {
  /// Where the comics go: the library, as it is set when each arrives.
  final LibraryStore Function() store;

  /// Where a file is written as it arrives, before it goes into the
  /// library.
  final Directory staging;

  final StreamController<Upload> _uploads = StreamController.broadcast();

  UploadServer({required this.store, required this.staging, super.deviceName, super.logo, super.random});

  /// The files added, as each is.
  Stream<Upload> get uploads => _uploads.stream;

  @override
  Future<void> onStop() => _uploads.close();

  @override
  Future<bool> route(HttpRequest request, List<String> route) async {
    if (request.method == 'GET' && route.isEmpty) {
      page(request.response, _page());
      return true;
    }
    if (request.method == 'PUT' && route.length == 1 && route.first == kUploadPath) {
      await _receive(request);
      return true;
    }
    return false;
  }

  /// Writes the request's body to the staging folder, then into the
  /// library; answers with what happened, in words for the page.
  Future<void> _receive(HttpRequest request) async {
    final response = request.response;
    response.headers.contentType = ContentType.text;
    final sent = request.uri.queryParameters['name'] ?? '';
    final name = safeFileName(p.basename(sent));
    if (name.isEmpty || !kComicExtensions.contains(p.extension(name).toLowerCase())) {
      // The body unread: drained, so the connection closes cleanly.
      await request.drain<void>();
      response.statusCode = HttpStatus.unsupportedMediaType;
      response.write(l10n.uploadPageNotComic(sent));
      return;
    }
    await staging.create(recursive: true);
    final part = File(p.join(staging.path, '${code}_${DateTime.now().microsecondsSinceEpoch}.part'));
    try {
      await request.cast<List<int>>().pipe(part.openWrite());
      final id = await store().add(part, name);
      final savedAs = savedName(id);
      _uploads.add(Upload(sent, savedAs));
      response.write(l10n.uploadPageAdded(savedAs));
    } on Object {
      if (await part.exists()) await part.delete();
      response.statusCode = HttpStatus.internalServerError;
      response.write(l10n.uploadPageFailed);
    }
  }

  /// The page: choose files, send them one at a time, each with its
  /// progress and what came of it (the server's words).
  String _page() {
    final accept = (kComicExtensions.toList()..sort()).join(',');
    final failed = jsonEncode(l10n.uploadPageFailed).replaceAll('<', r'\u003c');
    final waiting = jsonEncode(l10n.uploadPageWaiting).replaceAll('<', r'\u003c');
    return shell(
        l10n.uploadPageTitle,
        '''
<form id="send" class="card">
<label>${t(l10n.uploadPageChoose)}<input id="files" type="file" multiple accept="$accept"></label>
<p><button class="wide">${t(l10n.uploadPageSend)}</button></p>
</form>
<div id="list"></div>
<p class="note">${t(l10n.uploadPageNote(app))}</p>''',
        script: '''
const form=document.getElementById("send"),files=document.getElementById("files"),list=document.getElementById("list");
form.addEventListener("submit",async e=>{e.preventDefault();
const rows=[...files.files].map(f=>{const row=document.createElement("div");row.className="card upload";
const name=document.createElement("div");name.className="name";name.textContent=f.name;
const bar=document.createElement("progress");bar.max=1;bar.value=0;
const said=document.createElement("div");said.className="said";said.textContent=$waiting;
row.append(name,bar,said);list.append(row);return {f,bar,said};});
files.value="";
for(const r of rows){await new Promise(done=>{const x=new XMLHttpRequest();
x.open("PUT","/$code/$kUploadPath?name="+encodeURIComponent(r.f.name));
x.upload.onprogress=e=>{if(e.lengthComputable)r.bar.value=e.loaded/e.total;};
x.onload=()=>{r.bar.value=1;r.said.textContent=x.responseText||$failed;r.said.className="said "+(x.status==200?"ok":"no");done();};
x.onerror=()=>{r.said.textContent=$failed;r.said.className="said no";done();};
x.send(r.f);});}});''');
  }

  @override
  String get css => '''
.upload .name{font-weight:600;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.upload progress{width:100%;margin:.4rem 0}
.upload .said{color:var(--dim);font-size:.9rem}.upload .said.ok{color:var(--ok)}.upload .said.no{color:var(--danger)}
''';
}

/// A comic's name in the library from its id: a path's file name, or a
/// granted folder's document's (its id a content URI, the name its last
/// part).
String savedName(String id) =>
    id.startsWith('content:') ? p.posix.basename(Uri.decodeComponent(Uri.parse(id).pathSegments.last)) : p.basename(id);
