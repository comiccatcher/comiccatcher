// A page served by the app to another device on the home network, for as
// long as a TV screen is open: catalog setup (setup_server.dart) and
// adding comics (upload_server.dart). Every path starts with the
// session's one-time code (anything else is not found); the pages share
// one look, in the app's language.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show protected;
import 'package:flutter/widgets.dart' show Locale;

import '../../l10n/l10n.dart';

/// The one-time code's length and letters (no look-alikes: it may be
/// typed from the screen).
const int kSetupCodeLength = 4;
const String kSetupCodeLetters = 'abcdefghjkmnpqrstuvwxyz23456789';

/// The port tried first, so the address is the same each time (another
/// program on it: a free one).
const int kPagePort = 8642;

/// The app logo's path, after the code.
const String kSetupLogoPath = 'logo.png';

/// A page server, for one session of its screen.
abstract class PageServer {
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

  PageServer({this.deviceName, this.logo, Random? random}) : code = _newCode(random ?? Random.secure());

  static String _newCode(Random random) =>
      String.fromCharCodes(List.generate(kSetupCodeLength, (_) => kSetupCodeLetters.codeUnitAt(random.nextInt(kSetupCodeLetters.length))));

  /// The port listened on, once started.
  int? get port => _server?.port;

  /// Whether the page is served over HTTPS.
  bool get secure => _secure;
  bool _secure = false;
  InternetAddress? _bind;

  /// The page's address at [host] (the TV's network address).
  String address(String host) => '${_secure ? 'https' : 'http'}://$host:$port/$code/';

  /// Listens on every network the TV is on ([bind]), on [port] if free,
  /// else on a free one; over HTTPS with [secure]'s certificate.
  Future<void> start({InternetAddress? bind, int port = kPagePort, SecurityContext? secure}) async {
    _bind = bind ?? InternetAddress.anyIPv4;
    await _listen(port, secure);
  }

  /// Listens again, over HTTPS with [secure]'s certificate or plain HTTP
  /// without; on the same port if it is still free. The same code.
  Future<void> restart({SecurityContext? secure}) async {
    final was = port ?? kPagePort;
    await _server?.close(force: true);
    await _listen(was, secure);
  }

  Future<void> _listen(int port, SecurityContext? secure) async {
    Future<HttpServer> bind(int port) =>
        secure == null ? HttpServer.bind(_bind, port) : HttpServer.bindSecure(_bind, port, secure);
    try {
      _server = await bind(port);
    } on SocketException {
      _server = await bind(0);
    }
    _secure = secure != null;
    _server!.listen((request) => unawaited(_handle(request)));
  }

  /// Stops listening ([onStop] first).
  Future<void> stop() async {
    await onStop();
    await _server?.close(force: true);
    _server = null;
  }

  /// What a server does as it stops.
  @protected
  Future<void> onStop() async {}

  /// Answers [request] at [route] (its path after the code): false when
  /// there is no such page.
  @protected
  Future<bool> route(HttpRequest request, List<String> route);

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    try {
      final parts = request.uri.pathSegments.where((p) => p.isNotEmpty).toList();
      if (parts.isEmpty || parts.first != code) {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      final rest = parts.skip(1).toList();
      final logo = this.logo;
      if (request.method == 'GET' && rest.length == 1 && rest.first == kSetupLogoPath && logo != null) {
        response.headers.contentType = ContentType('image', 'png');
        response.add(logo);
        return;
      }
      if (!await route(request, rest)) response.statusCode = HttpStatus.notFound;
    } catch (_) {
      response.statusCode = HttpStatus.badRequest;
    } finally {
      // The connection may be gone (the server stopped meanwhile).
      await response.close().catchError((_) {});
    }
  }

  /// [body] as the answer, an HTML page.
  @protected
  void page(HttpResponse response, String body) {
    response.headers.contentType = ContentType.html;
    // Not cached, not framed by other pages.
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    response.headers.set('X-Frame-Options', 'DENY');
    response.write(body);
  }

  // The pages: plain HTML and CSS (nothing fetched: the phone may reach the
  // TV with no internet), every value escaped. Colours: the app's Light and
  // Dark themes, as the phone is set.

  static const HtmlEscape _esc = HtmlEscape();

  /// The app, and the device it runs on if known (not escaped).
  @protected
  String get app => deviceName == null ? 'ComicCatcher' : l10n.setupPageApp(deviceName!);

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
''';

  /// A server's own style, after the shared one.
  @protected
  String get css => '';

  /// A page titled [title] around [body] (HTML), with [script] (its own
  /// code, no more) if any.
  @protected
  String shell(String title, String body, {String? script}) => '''<!DOCTYPE html>
<html lang="${t(l10n.localeName)}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>ComicCatcher: ${t(title)}</title>
<style>$_css$css</style></head>
<body><header>${logo == null ? '' : '<img class="logo" src="/$code/$kSetupLogoPath" alt="">'}ComicCatcher${deviceName == null ? '' : '<span class="device">${t(deviceName!)}</span>'}</header>
<main><h1>${t(title)}</h1>$body</main>${script == null ? '' : '<script>$script</script>'}</body></html>''';

  /// [s] in a page, escaped.
  String t(String s) => _esc.convert(s);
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
