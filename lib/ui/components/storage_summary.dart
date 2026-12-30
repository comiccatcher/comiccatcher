// Settings > Maintenance's storage: room left on the app data's partition,
// what the app keeps, by kind; Settings > Library: what is in the library
// folder, and room left on its partition. Low room in the danger colour
// (Maintenance's only when the app's own use is a good part of it).

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/metadata/formatting.dart';
import '../../data/local/storage_usage.dart';
import '../../data/platform/disk_space.dart';
import '../../l10n/l10n.dart';
import '../style/ui_constants.dart';

/// Marks each kind under "Used by the app".
const _kBullet = '•';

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
      // Red only when the app's own use is a good part of what is left.
      if (summary.space case final space?) _FreeSpace(space, low: space.lowFor(usage.total), colors: colors),
      Text(l.storageUsedByApp(formatFileSize(usage.total)), style: primary),
      // A bulleted line each.
      for (final kind in [
        l.storageCovers(formatFileSize(usage.covers)),
        l.storageDatabase(formatFileSize(usage.database)),
        l.storageOther(formatFileSize(usage.other)),
        if (usage.library > 0) l.storageLibrary(formatFileSize(usage.library)),
        // Where deleted comics went (iOS), to free in the Files app.
        if (usage.trash > 0) l.storageRecentlyDeleted(formatFileSize(usage.trash)),
      ])
        Text('$_kBullet $kind', style: secondary),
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
    final style = TextStyle(fontSize: UIConstants.s(14.0), color: colors['content_secondary']);
    if (usage == null) return Text('…', style: style);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.l10n.libraryFolderUsage(usage.files, formatFileSize(usage.bytes)), style: style),
      // Red when low, whatever filled it: downloads go here.
      if (usage.space case final space?) _FreeSpace(space, low: space.low, colors: colors),
    ]);
  }
}

/// "{free} free of {total}": the danger colour when [low].
class _FreeSpace extends StatelessWidget {
  final DiskSpace space;
  final bool low;
  final Map<String, Color> colors;
  const _FreeSpace(this.space, {required this.low, required this.colors});

  @override
  Widget build(BuildContext context) => Text(
        context.l10n.storageFreeOf(formatFileSize(space.free), formatFileSize(space.total)),
        key: const ValueKey('free-space'),
        style: TextStyle(
          fontSize: UIConstants.s(14.0),
          color: colors[low ? 'status_danger' : 'content_secondary'],
        ),
      );
}
