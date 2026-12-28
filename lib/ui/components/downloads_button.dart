// The header's downloads button and its list: a download icon whose badge
// counts the downloads under way, shown while there are any downloads to
// show; it opens the list (a popover, or a bottom sheet on phones) with
// each download's progress, cancel / remove, and Clear Completed. The
// downloaded comics themselves are in the Library.
//
// port: ui/app_layout.py (btn_downloads, download_badge,
//       _on_downloads_updated, DownloadPopover) and ui/views/downloads.py
//       (DownloadsView, DownloadTaskWidget)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/api/download_manager.dart';
import '../../data/providers.dart';
import '../style/header_theme.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import 'adaptive_panel.dart';
import 'app_icon.dart';

/// Python's texts.
const String kDownloadsTitle = 'Downloads';
const String kClearCompletedLabel = 'Clear Completed';
const String kNoDownloads = 'No active downloads';
const String kCancelDownloadTooltip = 'Cancel Download';
const String kRemoveDownloadTooltip = 'Remove from list';
const String kRetryLabel = 'Retry';

/// Python DownloadPopover's width.
const double kDownloadsPanelWidth = 350;

/// Python DownloadTaskWidget: padding, spacing, the title's and the status
/// line's font sizes, the progress bar's height, the x button and its icon,
/// Retry's icon, the corner radius.
const double kDownloadRowPad = 8;
const double kDownloadRowSpacing = 4;
const double kDownloadTitleFontSize = 12;
const double kDownloadStatusFontSize = 10;
const double kDownloadBarHeight = 4;
const double kDownloadActionSize = 24;
const double kDownloadActionIconSize = 18;
const double kRetryIconSize = 14;
const double kDownloadRowRadius = 4;

/// Downloads still going: the badge's count (Python active_count).
bool isActiveDownload(DownloadTask t) => t.status == kStatusDownloading || t.status == kStatusPending;

/// Downloads that are over: what Clear Completed removes.
bool isFinishedDownload(DownloadTask t) =>
    t.status == kStatusCompleted || t.status == kStatusFailed || t.status == kStatusCancelled;

/// The header's downloads button: nothing while there are no downloads.
class DownloadsButton extends ConsumerWidget {
  const DownloadsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(downloadTasksProvider);
    if (tasks.isEmpty) return const SizedBox.shrink();
    final active = tasks.values.where(isActiveDownload).length;
    return Builder(
      builder: (anchor) => IconButton(
        tooltip: kDownloadsTitle,
        icon: Badge(
          isLabelVisible: active > 0,
          label: Text('$active'),
          child: AppIcon('download', size: headerIconSize(context, 24.0)),
        ),
        onPressed: () => showAdaptivePanel<void>(
          anchor,
          width: kDownloadsPanelWidth,
          builder: (_) => const DownloadsPanel(),
        ),
      ),
    );
  }
}

/// Python DownloadsView: the title, Clear Completed, and the downloads,
/// newest first.
class DownloadsPanel extends ConsumerWidget {
  const DownloadsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = UIConstants.s;
    final colors = ref.watch(themeProvider).colors;
    // Emptied (Clear Completed, the last one removed): the header's button
    // goes, and the panel with it.
    ref.listen(downloadTasksProvider, (previous, next) {
      final route = ModalRoute.of(context);
      if (next.isEmpty && (previous?.isNotEmpty ?? false) && (route?.isCurrent ?? false)) {
        Navigator.of(context).pop();
      }
    });
    final tasks = ref.watch(downloadTasksProvider).values.toList().reversed.toList();
    final manager = ref.read(downloadManagerProvider);
    final pad = EdgeInsets.symmetric(horizontal: UIConstants.layoutMarginDefault);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: UIConstants.layoutMarginDefault),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: pad,
              child: Row(children: [
                Expanded(
                  child: Text(kDownloadsTitle,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: UIConstants.fontSizeSectionHeader,
                          fontWeight: FontWeight.bold,
                          color: colors['content_primary'])),
                ),
                OutlinedButton(
                  onPressed: tasks.any(isFinishedDownload) ? manager.clearCompleted : null,
                  child: const Text(kClearCompletedLabel),
                ),
              ]),
            ),
            SizedBox(height: s(kDownloadRowSpacing)),
            if (tasks.isEmpty)
              Padding(
                padding: EdgeInsets.all(UIConstants.layoutMarginDefault),
                child: Text(kNoDownloads,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors['content_secondary'], fontStyle: FontStyle.italic)),
              ),
            for (final t in tasks)
              Padding(
                padding: pad.add(EdgeInsets.only(bottom: s(kDownloadRowSpacing))),
                child: _DownloadRow(task: t, colors: colors, manager: manager),
              ),
          ],
        ),
      ),
    );
  }
}

/// Python DownloadTaskWidget: the title and x (cancel, or remove when over),
/// the status and percentage, the bar (green when done, red when failed or
/// cancelled). A failure also shows its error and Retry.
class _DownloadRow extends StatelessWidget {
  final DownloadTask task;
  final Map<String, Color> colors;
  final DownloadManager manager;

  const _DownloadRow({required this.task, required this.colors, required this.manager});

  @override
  Widget build(BuildContext context) {
    final s = UIConstants.s;
    final active = isActiveDownload(task);
    // Unknown size (or not started): a moving bar, no percentage.
    final known = task.status != kStatusPending && task.progress >= 0;
    final progress = known ? task.progress.clamp(0.0, 1.0) : null;
    final barColor = switch (task.status) {
      kStatusCompleted => colors['status_success'],
      kStatusFailed || kStatusCancelled => colors['status_danger'],
      _ => colors['brand_primary'],
    };
    final small = TextStyle(fontSize: s(kDownloadStatusFontSize), color: colors['content_secondary']);
    return Container(
      padding: EdgeInsets.all(s(kDownloadRowPad)),
      decoration: BoxDecoration(
        color: colors['bg_sidebar'],
        border: Border.all(color: colors['layout_divider']!),
        borderRadius: BorderRadius.circular(s(kDownloadRowRadius)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Text(task.title,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: s(kDownloadTitleFontSize), color: colors['content_primary'])),
          ),
          IconButton(
            tooltip: active ? kCancelDownloadTooltip : kRemoveDownloadTooltip,
            icon: AppIcon('close', size: s(kDownloadActionIconSize), color: colors['content_secondary']),
            padding: EdgeInsets.zero,
            constraints: BoxConstraints.tightFor(width: s(kDownloadActionSize), height: s(kDownloadActionSize)),
            onPressed: () => active ? manager.cancelDownload(task.bookId) : manager.removeTask(task.bookId),
          ),
        ]),
        SizedBox(height: s(kDownloadRowSpacing)),
        Row(children: [
          Text(task.status, style: small),
          const Spacer(),
          if (progress != null)
            Text('${(progress * 100).floor()}%',
                style: small.copyWith(fontWeight: FontWeight.bold, color: colors['content_primary'])),
        ]),
        SizedBox(height: s(kDownloadRowSpacing)),
        LinearProgressIndicator(
          value: active ? progress : (task.status == kStatusCompleted ? 1 : progress ?? 0),
          minHeight: s(kDownloadBarHeight),
          backgroundColor: colors['bg_item_hover'],
          color: barColor,
        ),
        if (task.status == kStatusFailed) ...[
          if (task.error != null) ...[
            SizedBox(height: s(kDownloadRowSpacing)),
            Text(task.error!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: small.copyWith(color: colors['status_danger'])),
          ],
          SizedBox(height: s(kDownloadRowSpacing)),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: AppIcon('download', size: s(kRetryIconSize), color: colors['brand_primary']),
              label: const Text(kRetryLabel),
              onPressed: () => manager.startDownload(task.bookId, task.title, task.url, task.headers),
            ),
          ),
        ],
      ]),
    );
  }
}
