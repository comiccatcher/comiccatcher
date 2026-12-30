// HTTPS for the pages the TV serves to another device (page_server.dart):
// a self-signed certificate this install makes the first time it is asked
// for, then keeps in the app's data folder. Its own, not one shipped in the
// app: a shipped key would be in every copy, so anyone could pose as the TV
// to a browser that had accepted it. The browser warns the first time (no
// authority signed it) and remembers the answer.

import 'dart:io';
import 'dart:isolate';

import 'package:basic_utils/basic_utils.dart';
import 'package:path/path.dart' as p;

/// The files kept, in the app's data folder.
const String kPageCertificateFile = 'page_certificate.pem';
const String kPageKeyFile = 'page_key.pem';

/// How long a certificate lasts (days).
const int kPageCertificateDays = 3650;

/// The name in the certificate (the browser shows it).
const String kPageCertificateName = 'ComicCatcher';

/// A certificate and its private key, as PEM.
class PageCertificate {
  final String certificate;
  final String key;
  const PageCertificate(this.certificate, this.key);

  /// For HttpServer.bindSecure.
  SecurityContext context() => SecurityContext()
    ..useCertificateChainBytes(certificate.codeUnits)
    ..usePrivateKeyBytes(key.codeUnits);
}

/// A new certificate: an EC P-256 key, signed by itself.
PageCertificate makePageCertificate() {
  final pair = CryptoUtils.generateEcKeyPair();
  final privateKey = pair.privateKey as ECPrivateKey;
  final csr = X509Utils.generateEccCsrPem({'CN': kPageCertificateName}, privateKey, pair.publicKey as ECPublicKey);
  return PageCertificate(
    X509Utils.generateSelfSignedCertificate(privateKey, csr, kPageCertificateDays,
        serialNumber: DateTime.now().millisecondsSinceEpoch.toString()),
    CryptoUtils.encodeEcPrivateKeyToPem(privateKey),
  );
}

/// The certificate kept in [dir]; made (off the UI's thread) and kept
/// there if there is none yet.
Future<PageCertificate> pageCertificate(String dir) async {
  final cert = File(p.join(dir, kPageCertificateFile));
  final key = File(p.join(dir, kPageKeyFile));
  if (await cert.exists() && await key.exists()) {
    return PageCertificate(await cert.readAsString(), await key.readAsString());
  }
  final made = await Isolate.run(makePageCertificate);
  await Directory(dir).create(recursive: true);
  await key.writeAsString(made.key, flush: true);
  await cert.writeAsString(made.certificate, flush: true);
  return made;
}
