import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/opds.dart';
import '../../data/local/database.dart';
import '../../data/providers.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';
import '../components/app_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../keys/view_help.dart';

class SearchItemWidget extends StatelessWidget {
  final String text;
  final bool isPinned;
  final VoidCallback onClicked;
  final VoidCallback onPinRequested;
  final VoidCallback onRemoveRequested;
  final Map<String, Color> colors;
  final double Function(double) s;

  const SearchItemWidget({
    super.key,
    required this.text,
    required this.isPinned,
    required this.onClicked,
    required this.onPinRequested,
    required this.onRemoveRequested,
    required this.colors,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onClicked,
      child: Container(
        height: s(40.0),
        padding: EdgeInsets.symmetric(horizontal: s(10.0)),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors['layout_divider']!, width: s(1.0))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: colors['content_primary'],
                  fontSize: s(14.0),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!isPinned)
              IconButton(
                icon: AppIcon('star', size: s(18.0), color: colors['content_secondary']),
                onPressed: onPinRequested,
                tooltip: 'Pin to favorites',
                padding: EdgeInsets.zero,
                constraints: BoxConstraints.tightFor(width: s(24.0), height: s(24.0)),
                splashRadius: s(16.0),
              ),
            SizedBox(width: s(8.0)),
            IconButton(
              icon: AppIcon('close', size: s(18.0), color: colors['content_secondary']),
              onPressed: onRemoveRequested,
              tooltip: 'Remove',
              padding: EdgeInsets.zero,
              constraints: BoxConstraints.tightFor(width: s(24.0), height: s(24.0)),
              splashRadius: s(16.0),
            ),
          ],
        ),
      ),
    );
  }
}

class SearchRootView extends ConsumerStatefulWidget {
  final Feed feed;
  final void Function(String query) onSearch;

  const SearchRootView({
    super.key,
    required this.feed,
    required this.onSearch,
  });

  @override
  ConsumerState<SearchRootView> createState() => _SearchRootViewState();
}

class _SearchRootViewState extends ConsumerState<SearchRootView> {
  final TextEditingController _searchController = TextEditingController();
  List<String> _history = [];
  List<String> _pinned = [];
  bool _isLoading = true;
  late SharedPreferences _prefs;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    setState(() {
      _history = _prefs.getStringList('search_history') ?? [];
      _pinned = _prefs.getStringList('search_pinned') ?? [];
      _isLoading = false;
    });
  }

  Future<void> _savePrefs() async {
    await _prefs.setStringList('search_history', _history);
    await _prefs.setStringList('search_pinned', _pinned);
  }

  void _submitSearch([String? explicitQuery]) {
    final q = explicitQuery ?? _searchController.text.trim();
    if (q.isNotEmpty) {
      if (!_history.contains(q) && !_pinned.contains(q)) {
        setState(() {
          _history.insert(0, q);
          if (_history.length > 50) _history.removeLast();
        });
        _savePrefs();
      }
      widget.onSearch(q);
    }
  }

  void _pinSearch(String query) {
    setState(() {
      _history.remove(query);
      if (!_pinned.contains(query)) {
        _pinned.insert(0, query);
      }
    });
    _savePrefs();
  }

  void _removeSearch(String query, bool fromPinned) {
    setState(() {
      if (fromPinned) {
        _pinned.remove(query);
      } else {
        _history.remove(query);
      }
    });
    _savePrefs();
  }

  void _clearHistory() {
    setState(() {
      _history.clear();
    });
    _savePrefs();
  }

  /// Python SearchRootView get_help_popover_*: its keys come later.
  @override
  Widget build(BuildContext context) => ViewHelp(title: 'Search Dashboard', child: _buildView(context));

  Widget _buildView(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    double s(double val) => UIConstants.s(val);

    return SingleChildScrollView(
      padding: EdgeInsets.all(s(32.0)),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: s(600.0)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: s(40.0)),
              Text(
                'Search Catalog',
                style: TextStyle(
                  fontSize: s(24.0),
                  fontWeight: FontWeight.bold,
                  color: colors['content_primary'],
                ),
              ),
              SizedBox(height: s(24.0)),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: TextStyle(color: colors['content_primary']),
                      decoration: InputDecoration(
                        hintText: 'Enter search query...',
                        hintStyle: TextStyle(color: colors['content_secondary']),
                        filled: true,
                        fillColor: colors['bg_item_hover'],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(s(8.0)),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: s(16.0),
                          vertical: s(14.0),
                        ),
                      ),
                      onSubmitted: (_) => _submitSearch(),
                    ),
                  ),
                  SizedBox(width: s(12.0)),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors['brand_primary'],
                      foregroundColor: colors['text_on_accent'],
                      padding: EdgeInsets.symmetric(
                        horizontal: s(24.0),
                        vertical: s(18.0),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(s(8.0)),
                      ),
                    ),
                    icon: AppIcon('search', color: colors['text_on_accent'], size: s(20.0)),
                    label: const Text('Search'),
                    onPressed: _submitSearch,
                  ),
                ],
              ),
              SizedBox(height: s(40.0)),
              if (!_isLoading)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('🕒 History', style: TextStyle(color: colors['content_secondary'], fontWeight: FontWeight.bold, fontSize: s(14.0))),
                          SizedBox(height: s(12.0)),
                          Container(
                            decoration: BoxDecoration(
                              color: colors['bg_sidebar'],
                              borderRadius: BorderRadius.circular(s(8.0)),
                              border: Border.all(color: colors['layout_divider']!),
                            ),
                            child: ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _history.length,
                              itemBuilder: (context, i) {
                                return SearchItemWidget(
                                  text: _history[i],
                                  isPinned: false,
                                  onClicked: () => _submitSearch(_history[i]),
                                  onPinRequested: () => _pinSearch(_history[i]),
                                  onRemoveRequested: () => _removeSearch(_history[i], false),
                                  colors: colors,
                                  s: s,
                                );
                              },
                            ),
                          ),
                          if (_history.isNotEmpty)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _clearHistory,
                                child: Text('Clear History', style: TextStyle(color: colors['brand_primary'], fontSize: s(12.0))),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(width: s(40.0)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('⭐ Favorites', style: TextStyle(color: colors['content_secondary'], fontWeight: FontWeight.bold, fontSize: s(14.0))),
                          SizedBox(height: s(12.0)),
                          Container(
                            decoration: BoxDecoration(
                              color: colors['bg_sidebar'],
                              borderRadius: BorderRadius.circular(s(8.0)),
                              border: Border.all(color: colors['layout_divider']!),
                            ),
                            child: ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _pinned.length,
                              itemBuilder: (context, i) {
                                return SearchItemWidget(
                                  text: _pinned[i],
                                  isPinned: true,
                                  onClicked: () => _submitSearch(_pinned[i]),
                                  onPinRequested: () {},
                                  onRemoveRequested: () => _removeSearch(_pinned[i], true),
                                  colors: colors,
                                  s: s,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
