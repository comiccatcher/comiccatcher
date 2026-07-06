import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/opds.dart';
import '../../data/local/database.dart';
import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import '../style/theme_manager.dart';
import 'feed_tab_content.dart';
import '../../utils/logger.dart';

final _logger = getLogger('nav');

class FeedBrowserView extends ConsumerStatefulWidget {
  final Feed feed;

  const FeedBrowserView({super.key, required this.feed});

  @override
  ConsumerState<FeedBrowserView> createState() => _FeedBrowserViewState();
}

class _FeedBrowserViewState extends ConsumerState<FeedBrowserView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final GlobalKey<FeedTabContentState> _browseKey = GlobalKey<FeedTabContentState>();
  final GlobalKey<FeedTabContentState> _searchKey = GlobalKey<FeedTabContentState>();

  @override
  void initState() {
    super.initState();
    _logger.fine('[browser] Entered feed "${widget.feed.name}" from catalog list. Initializing Browse tab.');
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final tabName = _tabController.index == 0 ? 'browse' : 'search';
        _logger.fine('[browser] Switched top tab to: $tabName');
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _canPop() {
    final activeKey = _tabController.index == 0 ? _browseKey : _searchKey;
    final state = activeKey.currentState;
    if (state != null) {
      return !state.canPopNavigation();
    }
    return true; // Let system pop if no state
  }

  void _handlePop() {
    final activeKey = _tabController.index == 0 ? _browseKey : _searchKey;
    final state = activeKey.currentState;
    if (state != null && state.canPopNavigation()) {
      state.popNavigation();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;

    final activeKey = _tabController.index == 0 ? _browseKey : _searchKey;
    final state = activeKey.currentState;
    String browserTitle = state?.currentTitle ?? '';
    final subtitle = state?.currentSubtitle;
    if (subtitle != null && subtitle.isNotEmpty) {
      browserTitle = '$browserTitle | $subtitle';
    }

    Widget logo;
    if (widget.feed.iconUrl != null && widget.feed.iconUrl!.isNotEmpty) {
      logo = Image.network(
        widget.feed.iconUrl!,
        width: 18,
        height: 18,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => AppIcon('feeds', size: 18, color: colors['content_primary']),
      );
    } else {
      logo = AppIcon('feeds', size: 18, color: colors['content_primary']);
    }

    final pillButton = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          final activeKey = _tabController.index == 0 ? _browseKey : _searchKey;
          final state = activeKey.currentState;
          if (state != null) {
            state.popToRoot();
          }
        },
        borderRadius: BorderRadius.circular(24.0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
          decoration: BoxDecoration(
            color: colors['bg_item_hover'],
            border: Border.all(color: colors['layout_divider'] ?? Colors.grey, width: 1.0),
            borderRadius: BorderRadius.circular(24.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              logo,
              const SizedBox(width: 8),
              Text(
                widget.feed.name,
                style: TextStyle(
                  color: colors['content_primary'],
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return PopScope(
      canPop: _canPop(),
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handlePop();
      },
      child: Scaffold(
        backgroundColor: colors['bg_main'],
        appBar: AppBar(
          actions: [
            IconButton(
              icon: Icon(Icons.refresh, color: colors['content_primary']),
              tooltip: 'Refresh Feed',
              onPressed: () {
                final activeKey = _tabController.index == 0 ? _browseKey : _searchKey;
                final state = activeKey.currentState;
                if (state != null) {
                  state.refreshFeed();
                }
              },
            ),
          ],
          title: Row(
            children: [
              pillButton,
              if (browserTitle.isNotEmpty && browserTitle != widget.feed.name) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    browserTitle,
                    style: TextStyle(
                      fontSize: 16,
                      color: colors['content_primary']?.withValues(alpha: 0.7),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
          backgroundColor: colors['bg_sidebar'],
          iconTheme: IconThemeData(color: colors['content_primary']),
          elevation: 0,
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.explore, size: 18),
                    SizedBox(width: 8),
                    Text("Browse"),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search, size: 18),
                    SizedBox(width: 8),
                    Text("Search"),
                  ],
                ),
              ),
            ],
            indicatorColor: colors['brand_primary'],
            labelColor: colors['brand_primary'],
            unselectedLabelColor: colors['content_secondary'],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            FeedTabContent(
              key: _browseKey, 
              feed: widget.feed, 
              tabMode: 'browse',
              onNavigationChanged: () => setState(() {}),
            ),
            FeedTabContent(
              key: _searchKey, 
              feed: widget.feed, 
              tabMode: 'search',
              onNavigationChanged: () => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }
}

