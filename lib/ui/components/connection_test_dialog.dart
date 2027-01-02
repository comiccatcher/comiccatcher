// The result of "Test Connection": the catalog's icon (or the generic
// one), SUCCESS or CONNECTION FAILED, the details, and "Got it".
//
// port: ui/views/feed_management.py (ConnectionTestResultDialog)

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../data/feed/connection_test.dart';
import '../style/ui_constants.dart';
import 'app_icon.dart';
import 'opds_badge.dart';

// Python sizes (before UI scaling).
const double _kWidth = 400;
const double _kMargin = 25;
const double _kSpacing = 20;
const double _kIconSize = 80;
const double _kTitleFont = 20;
const double _kMessageFont = 13;
const double _kMessageLineHeight = 1.4;
const double _kButtonWidth = 120;

/// What [result] found, in the language (Python's messages); the
/// developers' note, with DEBUG=1, as it is.
String connectionTestMessage(AppLocalizations l, ConnectionTestResult result) {
  final error = result.error;
  final status = result.status;
  final message = switch (error) {
    final String e => l.connectionError(e),
    _ when !result.success => [l.connectionStatus(status ?? 0), if (result.cloudflare) l.connectionCloudflare].join('\n\n'),
    _ => l.connectionConnected(result.url, status!),
  };
  return [message, ?result.debugNote].join('\n\n');
}

Future<void> showConnectionTestResult(BuildContext context, ConnectionTestResult result, Map<String, Color> colors) =>
    showDialog<void>(
      context: context,
      builder: (context) => ConnectionTestDialog(result: result, colors: colors),
    );

class ConnectionTestDialog extends StatelessWidget {
  final ConnectionTestResult result;
  final Map<String, Color> colors;

  const ConnectionTestDialog({super.key, required this.result, required this.colors});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final icon = result.icon;
    final iconSize = s(_kIconSize);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final generic = AppIcon('feeds', size: iconSize, color: colors['content_primary']);
    return Dialog(
      backgroundColor: colors['bg_header'],
      child: SizedBox(
        width: s(_kWidth),
        child: Padding(
          padding: EdgeInsets.all(s(_kMargin)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: iconSize,
                child: icon == null
                    ? generic
                    : Image(
                        image: ResizeImage(
                          MemoryImage(icon.bytes),
                          width: (iconSize * 2 * dpr).round(),
                          height: (iconSize * 2 * dpr).round(),
                          policy: ResizeImagePolicy.fit,
                        ),
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (context, error, stack) => generic,
                      ),
              ),
              SizedBox(height: s(_kSpacing)),
              Text(
                result.success ? context.l10n.connectionSuccess : context.l10n.connectionFailed,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: s(_kTitleFont),
                  fontWeight: FontWeight.bold,
                  color: result.success ? colors['status_success'] : colors['status_danger'],
                ),
              ),
              SizedBox(height: s(_kSpacing)),
              Text(
                connectionTestMessage(context.l10n, result),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: s(_kMessageFont),
                  height: _kMessageLineHeight,
                  color: colors['content_primary'],
                ),
              ),
              // The kind of feed it answered with: the catalog list's badge.
              if (feedKindName(context.l10n, result.kind) case final kind? when result.success) ...[
                SizedBox(height: s(_kSpacing)),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OpdsBadge(kind: result.kind, size: s(kOpdsBadgeSize), colors: colors),
                    SizedBox(width: s(_kSpacing)),
                    Text(kind, style: TextStyle(fontSize: s(_kMessageFont), color: colors['content_primary'])),
                  ],
                ),
              ],
              SizedBox(height: s(_kSpacing)),
              Divider(height: 1, color: colors['layout_divider']),
              SizedBox(height: s(_kSpacing)),
              SizedBox(
                width: s(_kButtonWidth),
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.l10n.connectionGotIt, style: TextStyle(fontWeight: FontWeight.bold, color: colors['brand_primary'])),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
