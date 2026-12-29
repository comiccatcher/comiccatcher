// Settings > Maintenance's storage: what the app keeps, by kind, and room
// left on its partitions; and what is in the library folder.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/metadata/formatting.dart';
import '../../data/local/storage_usage.dart';
import '../../l10n/l10n.dart';
import '../style/ui_constants.dart';

class StorageSummaryView extends ConsumerWidget {
  final Map<String, Color> colors;
  const StorageSummaryView({super.key, required this.colors});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = UIConstants.s;
    final primary = TextStyle(fontSize: s(14.0), color: colors['content_primary']);
    final secondary = TextStyle(fontSize: s(14.0), color: colors['content_secondary']);
    // Nothing until it is counted (a big library takes a moment).
    final summary = ref.watch(storageSummaryProvider).value;
    if (summary == null) return Text('…', style: secondary);
    final usage = summary.usage;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l.storageUsedByApp(formatFileSize(usage.total)), style: primary),
      Text(
        [
          l.storageCovers(formatFileSize(usage.covers)),
          l.storageDatabase(formatFileSize(usage.database)),
          l.storageOther(formatFileSize(usage.other)),
          if (usage.library > 0) l.storageLibrary(formatFileSize(usage.library)),
        ].join(' · '),
        style: secondary,
      ),
      for (final part in summary.partitions) ...[
        SizedBox(height: s(8.0)),
        Text(
          part.appData && part.library
              ? l.storagePartitionBoth
              : part.appData
                  ? l.storagePartitionApp
                  : l.storagePartitionLibrary,
          style: primary,
        ),
        Text(l.storageFreeOf(formatFileSize(part.space.free), formatFileSize(part.space.total)), style: secondary),
      ],
    ]);
  }
}

/// Settings > Library Folder: what is in it, files and size.
class LibraryFolderUsageView extends ConsumerWidget {
  final Map<String, Color> colors;
  const LibraryFolderUsageView({super.key, required this.colors});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(libraryFolderUsageProvider).value;
    return Text(
      usage == null ? '…' : context.l10n.libraryFolderUsage(usage.files, formatFileSize(usage.bytes)),
      style: TextStyle(fontSize: UIConstants.s(14.0), color: colors['content_secondary']),
    );
  }
}
