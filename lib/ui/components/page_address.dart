// TV screens serving a page to another device (catalog setup, adding
// comics): the page's address as a QR code and as text, how to open it,
// and a note under it.

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/l10n.dart';
import '../style/ui_constants.dart';

/// Sizes (before UI scaling).
const double kTvSetupQrSize = 220;
const double kTvSetupGap = 24;
const double kTvSetupAddressSize = 22;

class PageAddress extends StatelessWidget {
  final String address;

  /// Under the address (what the page does, that it is unencrypted).
  final String note;
  final Map<String, Color> colors;

  const PageAddress({super.key, required this.address, required this.note, required this.colors});

  @override
  Widget build(BuildContext context) {
    double s(double v) => UIConstants.s(v);
    final text = TextStyle(color: colors['content_primary'], fontSize: s(16));
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Dark on light, as scanners expect.
      ColoredBox(
        color: Colors.white,
        child: QrImageView(data: address, size: s(kTvSetupQrSize), backgroundColor: Colors.white),
      ),
      SizedBox(width: s(kTvSetupGap)),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.l10n.tvSetupHowTo, style: text),
          SizedBox(height: s(kTvSetupGap / 2)),
          SelectableText(address,
              key: const Key('setup-address'),
              style: text.copyWith(fontSize: s(kTvSetupAddressSize), fontWeight: FontWeight.bold, color: colors['brand_primary'])),
          SizedBox(height: s(kTvSetupGap)),
          Text(note, style: text.copyWith(color: colors['content_secondary'])),
        ]),
      ),
    ]);
  }
}
