import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/providers.dart';
import '../../data/api/download_manager.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../keys/view_help.dart';
import '../style/header_theme.dart';

class DownloadsTab extends ConsumerWidget {
  const DownloadsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ViewHelp(title: kDefaultHelpTitle, child: _buildView(context, ref));

  Widget _buildView(BuildContext context, WidgetRef ref) {
    final downloadTasks = ref.watch(downloadTasksProvider);
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;

    double s(double val) => UIConstants.s(val);

    final tasksList = downloadTasks.values.toList();

    // Check if there are any clearable tasks
    final hasClearable = tasksList.any((t) =>
        t.status == kStatusCompleted ||
        t.status == kStatusFailed ||
        t.status == kStatusCancelled);

    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: AppBar(
        title: Text(
          'Downloads',
          style: TextStyle(
            fontSize: headerTitleSize(context),
            fontWeight: FontWeight.bold,
            color: colors['content_primary'],
          ),
        ),
        actions: [
          if (hasClearable)
            TextButton.icon(
              icon: AppIcon('action_delete', size: s(18.0), color: colors['status_danger']),
              label: Text(
                'Clear Finished',
                style: TextStyle(color: colors['status_danger'], fontSize: s(13.0)),
              ),
              onPressed: () {
                ref.read(downloadManagerProvider).clearCompleted();
              },
            ),
        ],
      ),
      body: tasksList.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    getIconData('download'),
                    size: s(64.0),
                    color: colors['content_secondary'],
                  ),
                  SizedBox(height: s(16.0)),
                  Text(
                    'No active downloads',
                    style: TextStyle(
                      fontSize: s(18.0),
                      color: colors['content_primary'],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: s(8.0)),
                  Text(
                    'Books downloaded from OPDS feeds will appear here.',
                    style: TextStyle(
                      fontSize: s(14.0),
                      color: colors['content_secondary'],
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: s(16.0), vertical: s(12.0)),
              itemCount: tasksList.length,
              separatorBuilder: (context, index) => SizedBox(height: s(8.0)),
              itemBuilder: (context, index) {
                final task = tasksList[index];
                return _buildTaskCard(context, ref, task, s, colors);
              },
            ),
    );
  }

  Widget _buildTaskCard(
    BuildContext context,
    WidgetRef ref,
    DownloadTask task,
    double Function(double) s,
    Map<String, Color> colors,
  ) {
    final showProgress = task.status == kStatusDownloading || task.status == kStatusPending;
    final isIndeterminate = task.status == kStatusPending || task.progress < 0;
    final progressVal = isIndeterminate ? null : task.progress.clamp(0.0, 1.0);

    Color statusColor = colors['content_secondary']!;
    if (task.status == kStatusCompleted) {
      statusColor = colors['status_success']!;
    } else if (task.status == kStatusFailed) {
      statusColor = colors['status_danger']!;
    } else if (task.status == kStatusCancelled) {
      statusColor = colors['status_danger']!;
    } else if (task.status == kStatusDownloading) {
      statusColor = colors['brand_primary']!;
    }

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(s(8.0)),
        side: BorderSide(color: colors['card_border']!, width: s(1.0)),
      ),
      child: Padding(
        padding: EdgeInsets.all(s(12.0)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: s(14.0),
                      color: colors['content_primary'],
                    ),
                  ),
                ),
                SizedBox(width: s(8.0)),
                GestureDetector(
                  onTap: () {
                    final manager = ref.read(downloadManagerProvider);
                    if (showProgress) {
                      manager.cancelDownload(task.bookId);
                    } else {
                      manager.removeTask(task.bookId);
                    }
                  },
                  child: Icon(
                    getIconData('close'),
                    size: s(18.0),
                    color: colors['content_secondary'],
                  ),
                ),
              ],
            ),
            SizedBox(height: s(8.0)),
            Row(
              children: [
                Text(
                  task.status,
                  style: TextStyle(
                    fontSize: s(12.0),
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
                const Spacer(),
                if (showProgress && !isIndeterminate)
                  Text(
                    '${(progressVal! * 100).toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: s(12.0),
                      fontWeight: FontWeight.bold,
                      color: colors['content_primary'],
                    ),
                  ),
              ],
            ),
            if (showProgress) ...[
              SizedBox(height: s(6.0)),
              ClipRRect(
                borderRadius: BorderRadius.circular(s(2.0)),
                child: LinearProgressIndicator(
                  value: progressVal,
                  backgroundColor: colors['bg_item_hover'],
                  color: colors['brand_primary'],
                  minHeight: s(4.0),
                ),
              ),
            ],
            if (task.status == kStatusFailed && task.error != null) ...[
              SizedBox(height: s(8.0)),
              Text(
                task.error!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: s(11.0),
                  color: colors['status_danger'],
                ),
              ),
              SizedBox(height: s(8.0)),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors['brand_primary'],
                  foregroundColor: colors['text_on_accent'],
                  padding: EdgeInsets.symmetric(horizontal: s(12.0), vertical: s(6.0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(s(4.0)),
                  ),
                ),
                icon: AppIcon('download', size: s(14.0)),
                label: Text('Retry', style: TextStyle(fontSize: s(12.0))),
                onPressed: () {
                  ref.read(downloadManagerProvider).startDownload(
                        task.bookId,
                        task.title,
                        task.url,
                      );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
