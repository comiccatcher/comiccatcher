// TV screens serving a page to another device (catalog setup, adding
// comics): the page's address as a QR code and as text, how to open it,
// a note on what the page does, whether what is sent is encrypted, and the
// HTTPS switch. PageServing runs the server for such a screen.

import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../data/providers.dart';
import '../../data/setup/page_server.dart';
import '../../l10n/l10n.dart';
import '../style/ui_constants.dart';
import 'book_card.dart' show kAppIconAsset;

/// Sizes (before UI scaling).
const double kTvSetupQrSize = 220;
const double kTvSetupGap = 24;
const double kTvSetupAddressSize = 22;

/// A screen's page server: started as it opens (over HTTPS when that is
/// on), listening again when the switch changes, stopped as it closes.
/// The screen makes [server] and calls [startServing] in its initState.
mixin PageServing<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  PageServer get server;

  /// The page's address; null while starting or with no network.
  String? pageAddress;
  bool pageStarted = false;

  /// The device's address on the network; null with none.
  String? _host;

  /// Changes of the switch, one at a time.
  Future<void> _switching = Future.value();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The page in the app's language (not the phone's).
    server.l10n = context.l10n;
  }

  /// Starts the server at the device's address ([host]) under its name
  /// ([name]).
  Future<void> startServing({required Future<String?> Function() host, required Future<String?> Function() name}) async {
    _host = await host();
    server.deviceName = await name();
    server.logo = await rootBundle.load(kAppIconAsset).then((b) => b.buffer.asUint8List(), onError: (Object _) => null);
    if (_host != null) await server.start(secure: await _security(ref.read(settingsProvider).pageHttps));
    if (!mounted) return;
    ref.listenManual(settingsProvider.select((s) => s.pageHttps), (_, https) {
      _switching = _switching.then((_) => _listenAgain(https));
    });
    setState(() {
      pageStarted = true;
      pageAddress = _host == null ? null : server.address(_host!);
    });
  }

  Future<SecurityContext?> _security(bool https) async =>
      https ? (await ref.read(pageCertificateProvider.future)).context() : null;

  Future<void> _listenAgain(bool https) async {
    if (_host == null || !mounted) return;
    final secure = await _security(https);
    if (!mounted) return;
    await server.restart(secure: secure);
    if (mounted) setState(() => pageAddress = server.address(_host!));
  }

  @override
  void dispose() {
    unawaited(server.stop());
    super.dispose();
  }
}

class PageAddress extends ConsumerWidget {
  final String address;

  /// Whether the page is served over HTTPS (the switch may be ahead of it
  /// a moment).
  final bool secure;

  /// Under the address: what the page does, if it needs saying.
  final String? note;
  final Map<String, Color> colors;

  const PageAddress({super.key, required this.address, required this.secure, this.note, required this.colors});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    double s(double v) => UIConstants.s(v);
    final text = TextStyle(color: colors['content_primary'], fontSize: s(16));
    final dim = text.copyWith(color: colors['content_secondary']);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Dark on light, as scanners expect.
      ColoredBox(
        color: Colors.white,
        child: QrImageView(data: address, size: s(kTvSetupQrSize), backgroundColor: Colors.white),
      ),
      SizedBox(width: s(kTvSetupGap)),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l.tvSetupHowTo, style: text),
          SizedBox(height: s(kTvSetupGap / 2)),
          Text(address,
              key: const Key('setup-address'),
              style: text.copyWith(fontSize: s(kTvSetupAddressSize), fontWeight: FontWeight.bold, color: colors['brand_primary'])),
          SizedBox(height: s(kTvSetupGap)),
          if (note != null) ...[
            Text(note!, style: dim),
            SizedBox(height: s(kTvSetupGap / 3)),
          ],
          Text(secure ? l.tvPageEncrypted : l.tvPageUnencrypted, key: const Key('page-security'), style: dim),
          SizedBox(height: s(kTvSetupGap / 2)),
          SwitchListTile(
            key: const Key('page-https'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.tvPageHttps, style: text),
            value: ref.watch(settingsProvider.select((st) => st.pageHttps)),
            onChanged: ref.read(settingsProvider.notifier).setPageHttps,
          ),
        ]),
      ),
    ]);
  }
}
