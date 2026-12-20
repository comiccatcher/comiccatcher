// Placeholder feed browser for the v2 rebuild.
//
// The v1 browser depended on `feed_tab_content.dart`, which was never
// committed (it exists only on the `bad-refactor` branch). The real browser is
// rebuilt in step 2 of docs/PORT_SPEC.md; the v1 implementation remains in git
// history on `devel` for reference. This stub keeps the existing navigation
// entry points (feeds tab, detail view links) compiling.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/local/database.dart';
import '../style/theme_manager.dart';

class FeedBrowserView extends ConsumerWidget {
  final Feed feed;

  const FeedBrowserView({super.key, required this.feed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = ref.watch(themeProvider).colors;
    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: AppBar(
        title: Text(feed.name),
        backgroundColor: colors['bg_sidebar'],
        foregroundColor: colors['content_primary'],
        elevation: 0,
      ),
      body: Center(
        child: Text(
          'Feed browser is being rebuilt (v2, step 2).',
          style: TextStyle(color: colors['content_secondary']),
        ),
      ),
    );
  }
}
