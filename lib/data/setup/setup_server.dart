// TV mode's catalog setup from another device: a small web server in the
// app, open only while the TV's setup screen is. A phone or laptop on the
// same network opens its page (the address and a QR code on the TV) to
// add, edit or delete catalogs, typing or pasting there. Every request
// must carry the session's one-time code; every change waits for the TV
// to accept it. Plain HTTP for now: the screen says the details cross the
// home network unencrypted while it is open.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../core/util/header_lines.dart';
import '../feed/feed_save.dart';
import '../feed/feed_session.dart' show kPagingModePaged, kPagingModeScrolled;
import '../images/feed_icon_store.dart';
import '../local/database.dart';
import '../opds/opds_http.dart';

/// The one-time code's length and letters (no look-alikes: it may be
/// typed from the screen).
const int kSetupCodeLength = 8;
const String kSetupCodeLetters = 'abcdefghjkmnpqrstuvwxyz23456789';

/// The most a form may send.
const int kSetupMaxBody = 64 * 1024;

/// How long a change waits for the TV before the page gives up on it.
const Duration kSetupDecisionWait = Duration(minutes: 5);

/// A change sent from the setup page.
sealed class SetupChange {
  const SetupChange();
}

/// Add a catalog ([existing] null) or edit one.
class SetupSave extends SetupChange {
  final Feed? existing;
  final FeedDraft draft;
  const SetupSave(this.draft, {this.existing});
}

class SetupDelete extends SetupChange {
  final Feed feed;
  const SetupDelete(this.feed);
}

/// A change waiting for the TV to accept or reject it.
class PendingChange {
  final SetupChange change;
  final Completer<bool> _decision = Completer();
  PendingChange(this.change);

  bool get decided => _decision.isCompleted;

  /// True once accepted; false once rejected (or given up on).
  Future<bool> get decision => _decision.future;
  void accept() => _decide(true);
  void reject() => _decide(false);

  void _decide(bool yes) {
    if (!_decision.isCompleted) _decision.complete(yes);
  }
}

/// The server, for one session of the setup screen.
class SetupServer {
  final AppDatabase db;
  final FeedIconStore icons;

  /// The session's one-time code, the first part of every path.
  final String code;

  HttpServer? _server;
  final StreamController<PendingChange> _changes = StreamController.broadcast();
  final List<PendingChange> _waiting = [];

  SetupServer({required this.db, required this.icons, Random? random})
      : code = _newCode(random ?? Random.secure());

  static String _newCode(Random random) =>
      String.fromCharCodes(List.generate(kSetupCodeLength, (_) => kSetupCodeLetters.codeUnitAt(random.nextInt(kSetupCodeLetters.length))));

  /// Changes as they are sent, for the TV to decide.
  Stream<PendingChange> get changes => _changes.stream;

  /// The port listened on, once started.
  int? get port => _server?.port;

  /// The page's address at [host] (the TV's network address).
  String address(String host) => 'http://$host:$port/$code/';

  /// Listens on every network the TV is on ([bind]), on a free port.
  Future<void> start({InternetAddress? bind}) async {
    _server = await HttpServer.bind(bind ?? InternetAddress.anyIPv4, 0);
    _server!.listen((request) => unawaited(_handle(request)));
  }

  /// Stops listening; changes still waiting are rejected.
  Future<void> stop() async {
    for (final p in [..._waiting]) {
      p.reject();
    }
    await _server?.close(force: true);
    _server = null;
    await _changes.close();
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final parts = request.uri.pathSegments.where((p) => p.isNotEmpty).toList();
      if (parts.isEmpty || parts.first != code) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      final route = parts.skip(1).toList();
      final get = request.method == 'GET';
      final post = request.method == 'POST';
      if (get && route.isEmpty) return _page(response, await _listPage());
      if (get && route.length == 1 && route.first == 'add') return _page(response, _formPage(null));
      if (get && route.length == 2 && route.first == 'edit') {
        final feed = await db.getFeedById(route[1]);
        return feed == null ? _notFound(response) : _page(response, _formPage(feed));
      }
      if (post && route.length == 1 && (route.first == 'save' || route.first == 'delete')) {
        final form = await _form(request);
        if (form == null) {
          response.statusCode = HttpStatus.requestEntityTooLarge;
          return;
        }
        final change = route.first == 'save' ? await _saveChange(form) : await _deleteChange(form);
        if (change == null) return _notFound(response);
        return _page(response, await _decide(change));
      }
      response.statusCode = HttpStatus.notFound;
    } catch (_) {
      response.statusCode = HttpStatus.badRequest;
    } finally {
      // The connection may be gone (the server stopped meanwhile).
      await response.close().catchError((_) {});
    }
  }

  void _notFound(HttpResponse response) => response.statusCode = HttpStatus.notFound;

  void _page(HttpResponse response, String body) {
    response.headers.contentType = ContentType.html;
    // Not cached, not framed by other pages.
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    response.headers.set('X-Frame-Options', 'DENY');
    response.write(body);
  }

  /// The posted form's fields, or null when too large.
  Future<Map<String, String>?> _form(HttpRequest request) async {
    final bytes = <int>[];
    await for (final chunk in request) {
      bytes.addAll(chunk);
      if (bytes.length > kSetupMaxBody) return null;
    }
    return Uri.splitQueryString(utf8.decode(bytes));
  }

  Future<SetupChange?> _saveChange(Map<String, String> form) async {
    final id = form['id'] ?? '';
    final existing = id.isEmpty ? null : await db.getFeedById(id);
    if (id.isNotEmpty && existing == null) return null;
    // A secret left blank on an edit keeps the one saved (the page never
    // shows it).
    String? secret(String key, String? saved) => (form[key] ?? '').trim().isEmpty ? saved : form[key];
    return SetupSave(
      FeedDraft(
        name: form['name'] ?? '',
        url: form['url'] ?? '',
        authType: const {kAuthNone, kAuthBasic, kAuthBearer, kAuthApiKey}.contains(form['auth']) ? form['auth']! : kAuthNone,
        username: form['username'],
        password: secret('password', existing?.password),
        bearerToken: secret('token', existing?.bearerToken),
        apiKey: secret('apikey', existing?.apiKey),
        customHeaders: parseHeaderLines(form['headers'] ?? ''),
        verifySsl: form['verify'] == 'on',
        pagingMode: form['paging'] == kPagingModePaged ? kPagingModePaged : kPagingModeScrolled,
        skipDetailView: form['skip'] == 'on',
      ),
      existing: existing,
    );
  }

  Future<SetupChange?> _deleteChange(Map<String, String> form) async {
    final feed = await db.getFeedById(form['id'] ?? '');
    return feed == null ? null : SetupDelete(feed);
  }

  /// Hands [change] to the TV and waits for its answer; carries it out if
  /// accepted. The answer page.
  Future<String> _decide(SetupChange change) async {
    if (change is SetupSave && (change.draft.name.isEmpty || change.draft.url.isEmpty)) {
      return _result('A catalog needs a name and an address.');
    }
    final pending = PendingChange(change);
    _waiting.add(pending);
    _changes.add(pending);
    final yes = await pending.decision.timeout(kSetupDecisionWait, onTimeout: () {
      pending.reject();
      return false;
    });
    _waiting.remove(pending);
    if (!yes) return _result('Not saved: the change was declined on the TV.');
    switch (change) {
      case SetupSave(:final draft, :final existing):
        await saveFeed(db, icons, draft, existing: existing);
        return _result('Saved: "${draft.name}".');
      case SetupDelete(:final feed):
        await db.deleteFeed(feed.id);
        return _result('Deleted: "${feed.name}".');
    }
  }

  // The pages: plain HTML, every value escaped.

  static final HtmlEscape _esc = const HtmlEscape();

  String _shell(String title, String body) => '''<!DOCTYPE html>
<html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>ComicCatcher: ${_esc.convert(title)}</title>
<style>
body{font-family:system-ui,sans-serif;max-width:40em;margin:1em auto;padding:0 1em;background:#0b2a35;color:#f5f2d3}
a{color:#7fd3e6}input,select,textarea,button{font:inherit;width:100%;box-sizing:border-box;margin:.2em 0 .8em}
input[type=checkbox]{width:auto}label{display:block}li{margin:.6em 0}button{padding:.5em}
.row{display:flex;gap:.5em;align-items:center}.row form{flex:none}.row button{width:auto}
</style></head><body><h1>${_esc.convert(title)}</h1>$body</body></html>''';

  Future<String> _listPage() async {
    // As the app lists them.
    final feeds = await db.watchAllFeeds().first;
    final items = feeds.map((f) {
      final id = Uri.encodeComponent(f.id);
      return '<li><b>${_esc.convert(f.name)}</b><br><small>${_esc.convert(f.url)}</small>'
          '<div class="row"><a href="/$code/edit/$id">Edit</a>'
          '<form method="post" action="/$code/delete"><input type="hidden" name="id" value="${_esc.convert(f.id)}">'
          '<button>Delete</button></form></div></li>';
    }).join();
    return _shell('Catalogs on the TV',
        '<p><a href="/$code/add">Add a catalog</a></p><ul>${items.isEmpty ? '<li>None yet.</li>' : items}</ul>');
  }

  String _formPage(Feed? feed) {
    String v(String? s) => _esc.convert(s ?? '');
    String sel(bool on) => on ? ' selected' : '';
    String check(bool on) => on ? ' checked' : '';
    final auth = feed?.authType ?? kAuthNone;
    final kept = feed == null ? '' : ' placeholder="(unchanged)"';
    return _shell(feed == null ? 'Add a catalog' : 'Edit ${feed.name}', '''
<form method="post" action="/$code/save">
<input type="hidden" name="id" value="${v(feed?.id)}">
<label>Name<input name="name" required value="${v(feed?.name)}"></label>
<label>Address (URL)<input name="url" type="url" required value="${v(feed?.url)}"></label>
<label>Sign-in<select name="auth">
<option value="$kAuthNone"${sel(auth == kAuthNone)}>None</option>
<option value="$kAuthBasic"${sel(auth == kAuthBasic)}>Username and password</option>
<option value="$kAuthBearer"${sel(auth == kAuthBearer)}>Token</option>
<option value="$kAuthApiKey"${sel(auth == kAuthApiKey)}>API key</option></select></label>
<label>Username<input name="username" autocomplete="off" value="${v(feed?.username)}"></label>
<label>Password<input name="password" type="password" autocomplete="off"$kept></label>
<label>Token<input name="token" type="password" autocomplete="off"$kept></label>
<label>API key<input name="apikey" type="password" autocomplete="off"$kept></label>
<label>Custom headers (one "Name: value" a line)<textarea name="headers" rows="3">${v(feed == null ? '' : formatHeaderLines(customHeadersOf(feed)))}</textarea></label>
<label class="row"><input type="checkbox" name="verify"${check(feed?.verifySsl ?? true)}> Check the server's certificate</label>
<label>Paging<select name="paging">
<option value="$kPagingModeScrolled"${sel((feed?.pagingMode ?? kPagingModeScrolled) == kPagingModeScrolled)}>Scrolled</option>
<option value="$kPagingModePaged"${sel(feed?.pagingMode == kPagingModePaged)}>Paged</option></select></label>
<label class="row"><input type="checkbox" name="skip"${check(feed?.skipDetailView ?? false)}> Skip the book details screen</label>
<button>Send to the TV</button>
</form><p>The TV asks before saving. <a href="/$code/">Back to the list</a></p>''');
  }

  String _result(String message) =>
      _shell('ComicCatcher', '<p>${_esc.convert(message)}</p><p><a href="/$code/">Back to the list</a></p>');
}

/// The TV's address on its home network (IPv4, private ranges first), or
/// null with none.
Future<String?> lanAddress() async {
  final addresses = [
    for (final i in await NetworkInterface.list(type: InternetAddressType.IPv4))
      for (final a in i.addresses)
        if (!a.isLoopback && !a.isLinkLocal) a.address,
  ];
  bool private(String a) =>
      a.startsWith('192.168.') || a.startsWith('10.') || RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(a);
  addresses.sort((a, b) => (private(a) ? 0 : 1).compareTo(private(b) ? 0 : 1));
  return addresses.firstOrNull;
}
