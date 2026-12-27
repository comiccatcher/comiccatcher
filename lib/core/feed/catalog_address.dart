// A catalog's address as the catalog list shows it. Not in Python, which
// shows the whole address: some servers put a key in it (Kavita's OPDS
// address carries the user's API key in its path; others take one in the
// query), so only the server shows; the whole address is in the catalog's
// Edit dialog.

/// Stands for the rest of an address left out.
const String kAddressRest = '/…';

/// [url] cut to its server: scheme, host and port, with [kAddressRest]
/// when it had more. Any user name or password in it is dropped. An
/// address that can't be read shows only its scheme, if any.
String catalogServerAddress(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.host.isEmpty) {
    final scheme = uri?.scheme ?? '';
    return scheme.isEmpty ? kAddressRest.substring(1) : '$scheme:$kAddressRest';
  }
  final host = uri.host.contains(':') ? '[${uri.host}]' : uri.host; // IPv6
  final port = uri.hasPort ? ':${uri.port}' : '';
  final more = (uri.path.isNotEmpty && uri.path != '/') || uri.hasQuery || uri.hasFragment;
  return '${uri.scheme}://$host$port${more ? kAddressRest : ''}';
}
