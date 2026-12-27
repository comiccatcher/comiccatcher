// The debug bar on catalog pages: where the page is in its catalog and the
// addresses it came from, each with Copy. And the app's recent log, opened
// from Settings > Debug (any screen's, and on a phone, where the file can't
// be reached).
//
// port: ui/app_layout.py (debug_bar: history_counter, debug_url_text,
//       btn_copy; btn_logs and _show_logs_dialog's last 200 lines). Python
//       shows the bar on every screen but the reader when DEBUG=1 or
//       --debug, its Logs button in it; here the bar is on catalog pages,
//       with Settings > Debug or --debug, and Logs is in Settings. Python
//       shows the one history URL; a book's page here also gives its cover's.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../data/local/app_data.dart';
import '../../data/providers.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

/// Python _show_logs_dialog: the log's last lines shown.
const int kDebugLogLines = 200;

const String kDebugCopyLabel = 'Copy';
const String kDebugLogsTitle = 'Recent log';
const String kDebugLogEmpty = 'No log yet.';
const String kDebugCopiedNote = 'Copied';

/// The rows' labels: a catalog page's address, a book's, its cover's.
const String kDebugPageLabel = 'Page';
const String kDebugBookLabel = 'Book';
const String kDebugCoverLabel = 'Cover';

// Sizes before UI scaling.
const double _kPadH = 10;
const double _kPadV = 2;
const double _kGap = 8;
const double _kButtonHeight = 22;
const double _kButtonPadH = 8;
const double _kButtonFont = 9;
const double _kLabelWidth = 52;
const double _kLogFont = 11;

/// A page's address the bar shows: [label] (Page, Cover ...) and [url].
typedef DebugUrl = ({String label, String? url});

/// The debug bar, when it is on (else nothing): [position] (Python's
/// "[3/7]"; here the page's place in its catalog's trail) and one row per
/// address in [urls].
class DebugBar extends ConsumerWidget {
  final int? position;
  final List<DebugUrl> urls;

  const DebugBar({super.key, this.position, required this.urls});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(debugBarShownProvider)) return const SizedBox.shrink();
    final colors = ref.watch(themeProvider).colors;
    final s = UIConstants.s;
    final text = TextStyle(fontSize: UIConstants.fontSizeDebug, color: colors['content_secondary']);
    final strong = text.copyWith(fontWeight: FontWeight.bold);
    return Container(
      key: const ValueKey('debug-bar'),
      color: colors['bg_item_hover'],
      padding: EdgeInsets.symmetric(horizontal: s(_kPadH), vertical: s(_kPadV)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (i, u) in urls.indexed)
          Row(children: [
            if (i == 0 && position != null) ...[
              Text('[$position]', style: strong),
              SizedBox(width: s(_kGap)),
            ],
            SizedBox(width: s(_kLabelWidth), child: Text(u.label, style: strong)),
            SizedBox(width: s(_kGap)),
            Expanded(
              child: Text(u.url ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: text),
            ),
            SizedBox(width: s(_kGap)),
            _DebugButton(
              key: ValueKey('debug-copy-$i'),
              label: kDebugCopyLabel,
              colors: colors,
              onPressed: u.url == null ? null : () => _copy(context, u.url!),
            ),
          ]),
      ]),
    );
  }
}

Future<void> _copy(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text(kDebugCopiedNote), duration: Duration(milliseconds: 900)));
}

class _DebugButton extends StatelessWidget {
  final String label;
  final Map<String, Color> colors;
  final VoidCallback? onPressed;

  const _DebugButton({super.key, required this.label, required this.colors, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    return SizedBox(
      height: s(_kButtonHeight),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.symmetric(horizontal: s(_kButtonPadH)),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide(color: colors['layout_divider']!),
          foregroundColor: colors['content_primary'],
        ),
        onPressed: onPressed,
        child: Text(label, style: TextStyle(fontSize: s(_kButtonFont), fontWeight: FontWeight.bold)),
      ),
    );
  }
}

/// The last [kDebugLogLines] lines of the log at [path] (empty when none).
Future<String> readLogTail(String path, {int lines = kDebugLogLines}) async {
  final file = File(path);
  if (!await file.exists()) return '';
  final all = await file.readAsLines();
  return all.skip(all.length > lines ? all.length - lines : 0).join('\n');
}

/// Python _show_logs_dialog: the log's last lines, with Copy.
Future<void> showDebugLog(BuildContext context, WidgetRef ref) async {
  final dir = await ref.read(appDataDirProvider.future);
  final log = await readLogTail(p.join(dir, kLogFile));
  if (!context.mounted) return;
  final colors = ref.read(themeProvider).colors;
  final s = UIConstants.s;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text(kDebugLogsTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          reverse: true, // the newest lines in view
          child: SelectableText(
            log.isEmpty ? kDebugLogEmpty : log,
            style: TextStyle(fontFamily: 'monospace', fontSize: s(_kLogFont), color: colors['content_primary']),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: log.isEmpty ? null : () => _copy(dialogContext, log), child: const Text(kDebugCopyLabel)),
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Close')),
      ],
    ),
  );
}
