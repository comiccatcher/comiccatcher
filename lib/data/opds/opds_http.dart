// HTTP setup for talking to one OPDS server: auth, default headers, TLS.
//
// port: api/client.py (APIClient._setup_headers, _setup_auth)

import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../local/database.dart';

/// App identity sent as the User-Agent product.
const String kUserAgentProduct = 'comiccatcher';
const String kAppVersion = '2.0.0-dev';

/// Python `NETWORK_TIMEOUT` (seconds).
const Duration kNetworkTimeout = Duration(seconds: 30);

const String kAuthNone = 'none';
const String kAuthBasic = 'basic';
const String kAuthBearer = 'bearer';
const String kAuthApiKey = 'apikey';

const String kHeaderAuthorization = 'Authorization';
const String kHeaderApiKey = 'X-API-Key';
const String kHeaderUserAgent = 'User-Agent';
const String kHeaderAcceptLanguage = 'Accept-Language';

/// Credentials and TLS policy for one feed. Value type, so one HTTP client
/// (and cache) is shared by every screen using the same credentials.
class FeedAuth {
  final String authType;
  final String? username;
  final String? password;
  final String? bearerToken;
  final String? apiKey;
  final bool verifySsl;

  const FeedAuth({
    this.authType = kAuthNone,
    this.username,
    this.password,
    this.bearerToken,
    this.apiKey,
    this.verifySsl = true,
  });

  factory FeedAuth.fromFeed(Feed f) => FeedAuth(
        authType: f.authType,
        username: f.username,
        password: f.password,
        bearerToken: f.bearerToken,
        apiKey: f.apiKey,
        verifySsl: f.verifySsl,
      );

  @override
  bool operator ==(Object other) =>
      other is FeedAuth &&
      other.authType == authType &&
      other.username == username &&
      other.password == password &&
      other.bearerToken == bearerToken &&
      other.apiKey == apiKey &&
      other.verifySsl == verifySsl;

  @override
  int get hashCode => Object.hash(authType, username, password, bearerToken, apiKey, verifySsl);

  /// Never print credentials.
  @override
  String toString() => 'FeedAuth($authType)';
}

bool _set(String? s) => s != null && s.isNotEmpty;

String _basic(String user, String pass) => 'Basic ${base64.encode(utf8.encode('$user:$pass'))}';

/// Auth headers for [auth], as APIClient sets them. A profile with auth type
/// "none" but stored credentials (older configs) still sends them.
Map<String, String> authHeaders(FeedAuth auth) {
  final h = <String, String>{};
  switch (auth.authType) {
    case kAuthApiKey when _set(auth.apiKey):
      h[kHeaderApiKey] = auth.apiKey!;
    case kAuthBearer when _set(auth.bearerToken):
      h[kHeaderAuthorization] = 'Bearer ${auth.bearerToken}';
    case kAuthBasic when _set(auth.username) && _set(auth.password):
      h[kHeaderAuthorization] = _basic(auth.username!, auth.password!);
    case kAuthNone:
      if (_set(auth.bearerToken)) {
        h[kHeaderAuthorization] = 'Bearer ${auth.bearerToken}';
      } else if (_set(auth.username) && _set(auth.password)) {
        h[kHeaderAuthorization] = _basic(auth.username!, auth.password!);
      }
  }
  return h;
}

/// User-Agent and Accept-Language, as APIClient sets them.
Map<String, String> defaultHeaders({String? localeName, String? operatingSystem}) {
  final os = operatingSystem ?? Platform.operatingSystem;
  final kind = (os == 'android' || os == 'ios') ? 'Mobile' : 'Desktop';
  final osName = os.isEmpty ? os : '${os[0].toUpperCase()}${os.substring(1)}';
  final h = {kHeaderUserAgent: '$kUserAgentProduct/$kAppVersion ($osName; $kind)'};
  final locale = (localeName ?? Platform.localeName).split('.').first.replaceAll('_', '-');
  if (locale.isNotEmpty) h[kHeaderAcceptLanguage] = '$locale, *;q=0.5';
  return h;
}

/// Shown when Cloudflare answers with its browser check instead of the
/// catalog (no OPDS client can pass it).
const String kCloudflareChallengeMessage =
    "This server is protected by a Cloudflare browser check that OPDS apps can't pass.";

/// Whether [headers] are Cloudflare's browser check ("Just a moment..."):
/// Cloudflare marks the response with `cf-mitigated: challenge`.
bool isCloudflareChallenge(Headers? headers) =>
    headers?.value('cf-mitigated')?.toLowerCase() == 'challenge';

/// A Dio client for one feed's server.
Dio createOpdsDio(FeedAuth auth) {
  final dio = Dio(BaseOptions(
    connectTimeout: kNetworkTimeout,
    receiveTimeout: kNetworkTimeout,
    sendTimeout: kNetworkTimeout,
    followRedirects: true,
    responseType: ResponseType.plain,
    headers: {...defaultHeaders(), ...authHeaders(auth)},
  ));
  if (!auth.verifySsl) {
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => HttpClient()..badCertificateCallback = (cert, host, port) => true,
    );
  }
  return dio;
}
