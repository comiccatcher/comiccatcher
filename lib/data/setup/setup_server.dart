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
import 'dart:typed_data';
import 'dart:math';

import 'package:flutter/widgets.dart' show Locale;

import '../../core/util/header_lines.dart';
import '../../l10n/l10n.dart';
import '../feed/feed_save.dart';
import '../feed/feed_session.dart' show kPagingModePaged, kPagingModeScrolled;
import '../images/feed_icon_store.dart';
import '../local/database.dart';
import '../opds/opds_http.dart';

/// The one-time code's length and letters (no look-alikes: it may be
/// typed from the screen).
const int kSetupCodeLength = 8;
/// The app logo's path, after the code.
const String kSetupLogoPath = 'logo.png';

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

  /// The name the device serving the page goes by (its pages name it), if
  /// known.
  String? deviceName;

  /// The app's logo (PNG), for the pages' header; none without.
  Uint8List? logo;

  /// The pages' language: the app's (the TV's), whichever the phone's is.
  AppLocalizations l10n = lookupAppLocalizations(const Locale('en'));

  HttpServer? _server;
  final StreamController<PendingChange> _changes = StreamController.broadcast();
  final List<PendingChange> _waiting = [];

  SetupServer({required this.db, required this.icons, this.deviceName, this.logo, Random? random})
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
      final logo = this.logo;
      if (get && route.length == 1 && route.first == kSetupLogoPath && logo != null) {
        response.headers.contentType = ContentType('image', 'png');
        response.add(logo);
        return;
      }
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
      return _result(l10n.setupPageNeedsNameUrl, ok: false);
    }
    final pending = PendingChange(change);
    _waiting.add(pending);
    _changes.add(pending);
    final yes = await pending.decision.timeout(kSetupDecisionWait, onTimeout: () {
      pending.reject();
      return false;
    });
    _waiting.remove(pending);
    if (!yes) return _result(l10n.setupPageDeclined(_app), ok: false);
    switch (change) {
      case SetupSave(:final draft, :final existing):
        await saveFeed(db, icons, draft, existing: existing);
        return _result(l10n.setupPageSaved(draft.name), ok: true);
      case SetupDelete(:final feed):
        await db.deleteFeed(feed.id);
        return _result(l10n.setupPageDeleted(feed.name), ok: true);
    }
  }

  // The pages: plain HTML and CSS (no scripts, nothing fetched: the phone
  // may reach the TV with no internet), every value escaped. Colours: the
  // app's Light and Dark themes, as the phone is set.

  static final HtmlEscape _esc = const HtmlEscape();

  /// The app, and the device it runs on if known (not escaped).
  String get _app => deviceName == null ? 'ComicCatcher' : l10n.setupPageApp(deviceName!);

  static const String _css = '''
:root{color-scheme:light dark;--bg:#f5f6f8;--bar:#ffffff;--card:#ffffff;--fg:#1a1d21;--dim:#5a6270;
--line:#c8cdd4;--accent:#004bb0;--on-accent:#ffffff;--danger:#dc3545;--ok:#28a745;--radius:12px}
@media (prefers-color-scheme:dark){:root{--bg:#1e1e1e;--bar:#252526;--card:#252526;--fg:#e1e1e1;--dim:#a0a0a0;
--line:#333333;--accent:#007fd4;--danger:#f44336;--ok:#4caf50}}
*{box-sizing:border-box}
body{margin:0;font:16px/1.45 system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;background:var(--bg);color:var(--fg)}
header{position:sticky;top:0;background:var(--bar);border-bottom:1px solid var(--line);padding:.8rem 1rem;
display:flex;align-items:center;gap:.6rem;font-weight:600}
header .device{margin-left:auto;font-weight:400;color:var(--dim);font-size:.9rem;
overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
header .logo{width:1.8rem;height:1.8rem;border-radius:8px}
main{max-width:40rem;margin:0 auto;padding:1.2rem 1rem 3rem}
h1{font-size:1.5rem;margin:.2rem 0 1rem}
a{color:var(--accent)}
.card{background:var(--card);border:1px solid var(--line);border-radius:var(--radius);padding:1rem;margin:0 0 .8rem}
.feed{display:flex;gap:1rem;align-items:center}
.feed .info{flex:1;min-width:0}.feed .name{font-weight:600}
.feed .url{color:var(--dim);font-size:.85rem;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.actions{display:flex;gap:.5rem;align-items:center}.actions form{margin:0}
.btn,button{display:inline-block;font:inherit;font-weight:600;text-decoration:none;cursor:pointer;
border-radius:999px;padding:.55rem 1.1rem;border:1px solid var(--accent);background:var(--accent);color:var(--on-accent)}
.btn.quiet{background:transparent;color:var(--accent)}
.btn.danger{background:transparent;border-color:var(--danger);color:var(--danger)}
.btn.wide,button.wide{width:100%;padding:.8rem;text-align:center}
.empty{color:var(--dim);text-align:center;padding:2rem 1rem}
fieldset{border:1px solid var(--line);border-radius:var(--radius);background:var(--card);padding:.6rem 1rem 1rem;margin:0 0 1rem}
legend{font-weight:600;padding:0 .4rem}
label{display:block;margin:.7rem 0 0;color:var(--dim);font-size:.9rem}
input:not([type=checkbox]),select,textarea{display:block;width:100%;margin-top:.3rem;font:inherit;color:var(--fg);
background:var(--bg);border:1px solid var(--line);border-radius:8px;padding:.6rem .7rem}
input:focus,select:focus,textarea:focus{outline:2px solid var(--accent);outline-offset:1px}
label.switch{display:flex;align-items:center;justify-content:space-between;gap:1rem;color:var(--fg);font-size:1rem}
input[type=checkbox]{appearance:none;flex:none;width:2.8rem;height:1.6rem;border-radius:999px;background:var(--line);
position:relative;cursor:pointer;margin:0;transition:background .15s}
input[type=checkbox]::after{content:"";position:absolute;top:.2rem;left:.2rem;width:1.2rem;height:1.2rem;
border-radius:50%;background:#fff;transition:transform .15s}
input[type=checkbox]:checked{background:var(--accent)}input[type=checkbox]:checked::after{transform:translateX(1.2rem)}
.note{color:var(--dim);font-size:.9rem;text-align:center}
.result{text-align:center;padding:2rem 1rem}.result .mark{font-size:2.4rem;line-height:1}
.result.ok .mark{color:var(--ok)}.result.no .mark{color:var(--danger)}
@supports selector(:has(a)){.auth{display:none}
form:has(option[value="$kAuthBasic"]:checked) .auth-$kAuthBasic,
form:has(option[value="$kAuthBearer"]:checked) .auth-$kAuthBearer,
form:has(option[value="$kAuthApiKey"]:checked) .auth-$kAuthApiKey{display:block}}
''';

  String _shell(String title, String body) => '''<!DOCTYPE html>
<html lang="${_esc.convert(l10n.localeName)}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>ComicCatcher: ${_esc.convert(title)}</title>
<style>$_css</style></head>
<body><header>${logo == null ? '' : '<img class="logo" src="/$code/$kSetupLogoPath" alt="">'}ComicCatcher${deviceName == null ? '' : '<span class="device">${_esc.convert(deviceName!)}</span>'}</header>
<main><h1>${_esc.convert(title)}</h1>$body</main></body></html>''';

  /// [s] in a page, escaped.
  String t(String s) => _esc.convert(s);

  Future<String> _listPage() async {
    // As the app lists them.
    final feeds = await db.watchAllFeeds().first;
    final items = feeds.map((f) {
      final id = Uri.encodeComponent(f.id);
      return '<div class="card feed"><div class="info"><div class="name">${_esc.convert(f.name)}</div>'
          '<div class="url">${_esc.convert(f.url)}</div></div>'
          '<div class="actions"><a class="btn quiet" href="/$code/edit/$id">${t(l10n.commonEdit)}</a>'
          '<form method="post" action="/$code/delete"><input type="hidden" name="id" value="${_esc.convert(f.id)}">'
          '<button class="btn danger">${t(l10n.commonDelete)}</button></form></div></div>';
    }).join();
    return _shell(
        l10n.setupPageCatalogs,
        '${items.isEmpty ? '<div class="card empty">${t(l10n.setupPageNone)}</div>' : items}'
            '<p><a class="btn wide" href="/$code/add">${t(l10n.setupPageAdd)}</a></p>'
            '<p class="note">${t(l10n.setupPageAsksChange(_app))}</p>');
  }

  String _formPage(Feed? feed) {
    String v(String? s) => _esc.convert(s ?? '');
    String sel(bool on) => on ? ' selected' : '';
    String check(bool on) => on ? ' checked' : '';
    final auth = feed?.authType ?? kAuthNone;
    final kept = feed == null ? '' : ' placeholder="${t(l10n.setupPageUnchanged)}"';
    return _shell(feed == null ? l10n.setupPageAdd : l10n.setupPageEditTitle(feed.name), '''
<form method="post" action="/$code/save">
<input type="hidden" name="id" value="${v(feed?.id)}">
<fieldset><legend>${t(l10n.setupPageCatalog)}</legend>
<label>${t(l10n.setupPageName)}<input name="name" required value="${v(feed?.name)}"></label>
<label>${t(l10n.setupPageAddress)}<input name="url" type="url" required placeholder="https://" value="${v(feed?.url)}"></label>
</fieldset>
<fieldset><legend>${t(l10n.setupPageSignIn)}</legend>
<label>${t(l10n.setupPageMethod)}<select name="auth">
<option value="$kAuthNone"${sel(auth == kAuthNone)}>${t(l10n.setupPageAuthNone)}</option>
<option value="$kAuthBasic"${sel(auth == kAuthBasic)}>${t(l10n.setupPageAuthBasic)}</option>
<option value="$kAuthBearer"${sel(auth == kAuthBearer)}>${t(l10n.setupPageAuthToken)}</option>
<option value="$kAuthApiKey"${sel(auth == kAuthApiKey)}>${t(l10n.setupPageAuthApiKey)}</option></select></label>
<div class="auth auth-$kAuthBasic">
<label>${t(l10n.setupPageUsername)}<input name="username" autocomplete="off" value="${v(feed?.username)}"></label>
<label>${t(l10n.setupPagePassword)}<input name="password" type="password" autocomplete="off"$kept></label></div>
<div class="auth auth-$kAuthBearer"><label>${t(l10n.setupPageAuthToken)}<input name="token" type="password" autocomplete="off"$kept></label></div>
<div class="auth auth-$kAuthApiKey"><label>${t(l10n.setupPageAuthApiKey)}<input name="apikey" type="password" autocomplete="off"$kept></label></div>
</fieldset>
<fieldset><legend>${t(l10n.setupPageOptions)}</legend>
<label class="switch">${t(l10n.setupPageVerify)}<input type="checkbox" name="verify"${check(feed?.verifySsl ?? true)}></label>
<label class="switch">${t(l10n.setupPageSkip)}<input type="checkbox" name="skip"${check(feed?.skipDetailView ?? false)}></label>
<label>${t(l10n.setupPagePaging)}<select name="paging">
<option value="$kPagingModeScrolled"${sel((feed?.pagingMode ?? kPagingModeScrolled) == kPagingModeScrolled)}>${t(l10n.setupPageScrolled)}</option>
<option value="$kPagingModePaged"${sel(feed?.pagingMode == kPagingModePaged)}>${t(l10n.setupPagePaged)}</option></select></label>
<label>${t(l10n.setupPageHeaders)}<textarea name="headers" rows="3">${v(feed == null ? '' : formatHeaderLines(customHeadersOf(feed)))}</textarea></label>
</fieldset>
<button class="wide">${t(l10n.setupPageSend)}</button>
</form><p class="note">${t(l10n.setupPageAsksSave(_app))} <a href="/$code/">${t(l10n.setupPageBack)}</a></p>''');
  }

  /// The answer to a change: [ok] (done) or not.
  String _result(String message, {required bool ok}) => _shell(
      ok ? l10n.setupPageDone : l10n.setupPageNotDone,
      '<div class="card result ${ok ? 'ok' : 'no'}"><div class="mark">${ok ? '&#10003;' : '&#10005;'}</div>'
          '<p>${_esc.convert(message)}</p><a class="btn" href="/$code/">${t(l10n.setupPageBack)}</a></div>');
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
