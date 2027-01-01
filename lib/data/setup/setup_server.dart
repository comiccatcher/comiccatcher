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

import '../../core/util/header_lines.dart';
import '../feed/feed_save.dart';
import '../feed/feed_session.dart' show kPagingModePaged, kPagingModeScrolled;
import '../images/feed_icon_store.dart';
import '../local/database.dart';
import '../opds/opds_http.dart';
import 'page_server.dart';

export 'page_server.dart' show kSetupCodeLength, kSetupCodeLetters, kSetupLogoPath, lanAddress;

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
class SetupServer extends PageServer {
  final AppDatabase db;
  final FeedIconStore icons;

  final StreamController<PendingChange> _changes = StreamController.broadcast();
  final List<PendingChange> _waiting = [];

  SetupServer({required this.db, required this.icons, super.deviceName, super.logo, super.random});

  /// Changes as they are sent, for the TV to decide.
  Stream<PendingChange> get changes => _changes.stream;

  /// Changes still waiting are rejected.
  @override
  Future<void> onStop() async {
    for (final p in [..._waiting]) {
      p.reject();
    }
    await _changes.close();
  }

  @override
  Future<bool> route(HttpRequest request, List<String> route) async {
    final response = request.response;
    final get = request.method == 'GET';
    final post = request.method == 'POST';
    if (get && route.isEmpty) {
      page(response, await _listPage());
      return true;
    }
    if (get && route.length == 1 && route.first == 'add') {
      page(response, _formPage(null));
      return true;
    }
    if (get && route.length == 2 && route.first == 'edit') {
      final feed = await db.getFeedById(route[1]);
      if (feed == null) return false;
      page(response, _formPage(feed));
      return true;
    }
    if (post && route.length == 1 && (route.first == 'save' || route.first == 'delete')) {
      final form = await _form(request);
      if (form == null) {
        response.statusCode = HttpStatus.requestEntityTooLarge;
        return true;
      }
      final change = route.first == 'save' ? await _saveChange(form) : await _deleteChange(form);
      if (change == null) return false;
      page(response, await _decide(change));
      return true;
    }
    return false;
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
        labelFocus: form['focus'] == kLabelFocusSeries ? kLabelFocusSeries : kLabelFocusSent,
        layout: kCatalogLayouts.contains(form['layout']) ? form['layout']! : kCatalogLayoutMixed,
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
    if (!yes) return _result(l10n.setupPageDeclined(app), ok: false);
    switch (change) {
      case SetupSave(:final draft, :final existing):
        await saveFeed(db, icons, draft, existing: existing);
        return _result(l10n.setupPageSaved(draft.name), ok: true);
      case SetupDelete(:final feed):
        await db.deleteFeed(feed.id);
        return _result(l10n.setupPageDeleted(feed.name), ok: true);
    }
  }

  /// The sign-in fields shown for the method chosen (where the browser
  /// can tell).
  @override
  String get css => '''
@supports selector(:has(a)){.auth{display:none}
form:has(option[value="$kAuthBasic"]:checked) .auth-$kAuthBasic,
form:has(option[value="$kAuthBearer"]:checked) .auth-$kAuthBearer,
form:has(option[value="$kAuthApiKey"]:checked) .auth-$kAuthApiKey{display:block}}
''';

  Future<String> _listPage() async {
    // As the app lists them.
    final feeds = await db.watchAllFeeds().first;
    final items = feeds.map((f) {
      final id = Uri.encodeComponent(f.id);
      return '<div class="card feed"><div class="info"><div class="name">${t(f.name)}</div>'
          '<div class="url">${t(f.url)}</div></div>'
          '<div class="actions"><a class="btn quiet" href="/$code/edit/$id">${t(l10n.commonEdit)}</a>'
          '<form method="post" action="/$code/delete"><input type="hidden" name="id" value="${t(f.id)}">'
          '<button class="btn danger">${t(l10n.commonDelete)}</button></form></div></div>';
    }).join();
    return shell(
        l10n.setupPageCatalogs,
        '${items.isEmpty ? '<div class="card empty">${t(l10n.setupPageNone)}</div>' : items}'
            '<p><a class="btn wide" href="/$code/add">${t(l10n.setupPageAdd)}</a></p>'
            '<p class="note">${t(l10n.setupPageAsksChange(app))}</p>');
  }

  String _formPage(Feed? feed) {
    String v(String? s) => t(s ?? '');
    String sel(bool on) => on ? ' selected' : '';
    String check(bool on) => on ? ' checked' : '';
    final auth = feed?.authType ?? kAuthNone;
    final kept = feed == null ? '' : ' placeholder="${t(l10n.setupPageUnchanged)}"';
    return shell(feed == null ? l10n.setupPageAdd : l10n.setupPageEditTitle(feed.name), '''
<form method="post" action="/$code/save">
<input type="hidden" name="id" value="${v(feed?.id)}">
<fieldset><legend>${t(l10n.catalogConnection)}</legend>
<label>${t(l10n.setupPageName)}<input name="name" required value="${v(feed?.name)}"></label>
<label>${t(l10n.setupPageAddress)}<input name="url" type="url" required placeholder="https://" value="${v(feed?.url)}"></label>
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
<label class="switch">${t(l10n.setupPageVerify)}<input type="checkbox" name="verify"${check(feed?.verifySsl ?? true)}></label>
<label>${t(l10n.setupPageHeaders)}<textarea name="headers" rows="3">${v(feed == null ? '' : formatHeaderLines(customHeadersOf(feed)))}</textarea></label>
</fieldset>
<fieldset><legend>${t(l10n.catalogBrowsing)}</legend>
<label>${t(l10n.setupPagePaging)}<select name="paging">
<option value="$kPagingModeScrolled"${sel((feed?.pagingMode ?? kPagingModeScrolled) == kPagingModeScrolled)}>${t(l10n.setupPageScrolled)}</option>
<option value="$kPagingModePaged"${sel(feed?.pagingMode == kPagingModePaged)}>${t(l10n.setupPagePaged)}</option></select></label>
<label>${t(l10n.viewLayout)}<select name="layout">
<option value="$kCatalogLayoutCards"${sel(feed?.layout == kCatalogLayoutCards)}>${t(l10n.viewLayoutCards)}</option>
<option value="$kCatalogLayoutMixed"${sel((feed?.layout ?? kCatalogLayoutMixed) == kCatalogLayoutMixed)}>${t(l10n.viewLayoutMixed)}</option>
<option value="$kCatalogLayoutLists"${sel(feed?.layout == kCatalogLayoutLists)}>${t(l10n.viewLayoutLists)}</option></select></label>
<label>${t(l10n.libraryLabelFocus)}<select name="focus">
<option value="$kLabelFocusSent"${sel((feed?.labelFocus ?? kLabelFocusSent) != kLabelFocusSeries)}>${t(l10n.catalogLabelAsSent)}</option>
<option value="$kLabelFocusSeries"${sel(feed?.labelFocus == kLabelFocusSeries)}>${t(l10n.librarySeries)}</option></select></label>
<label class="switch">${t(l10n.setupPageSkip)}<input type="checkbox" name="skip"${check(feed?.skipDetailView ?? false)}></label>
</fieldset>
<button class="wide">${t(l10n.setupPageSend)}</button>
</form><p class="note">${t(l10n.setupPageAsksSave(app))} <a href="/$code/">${t(l10n.setupPageBack)}</a></p>''');
  }

  /// The answer to a change: [ok] (done) or not.
  String _result(String message, {required bool ok}) => shell(
      ok ? l10n.setupPageDone : l10n.setupPageNotDone,
      '<div class="card result ${ok ? 'ok' : 'no'}"><div class="mark">${ok ? '&#10003;' : '&#10005;'}</div>'
          '<p>${t(message)}</p><a class="btn" href="/$code/">${t(l10n.setupPageBack)}</a></div>');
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
