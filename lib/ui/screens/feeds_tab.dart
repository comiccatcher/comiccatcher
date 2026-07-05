import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/api/icon_discovery.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import 'feed_browser_view.dart';
import '../../utils/logger.dart';

final _logger = getLogger('nav');

class FeedsTab extends ConsumerStatefulWidget {
  const FeedsTab({super.key});

  @override
  ConsumerState<FeedsTab> createState() => _FeedsTabState();
}

class _FeedsTabState extends ConsumerState<FeedsTab> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _restoreLastFeed();
    });
  }

  Future<void> _restoreLastFeed() async {
    final settings = ref.read(settingsProvider);
    if (settings.lastFeedId.isNotEmpty) {
      final db = ref.read(databaseProvider);
      final feed = await db.getFeedById(settings.lastFeedId);
      if (feed != null && mounted) {
        _navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (context) => FeedBrowserView(feed: feed)),
        ).then((_) {
          if (mounted) {
            ref.read(settingsProvider.notifier).setLastFeedId('');
            _logger.fine('[browser] Returned to catalog list.');
          }
        });
      }
    } else {
      _logger.fine('[browser] Loaded catalog list.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: _navigatorKey,
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => const FeedsListScreen(),
        );
      },
    );
  }
}

class FeedsListScreen extends ConsumerWidget {
  const FeedsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feedsAsync = ref.watch(feedsStreamProvider);
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;

    double s(double val) => UIConstants.s(val);

    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: AppBar(
        title: Text(
          'Catalogs',
          style: TextStyle(
            fontSize: s(20.0),
            fontWeight: FontWeight.bold,
            color: colors['content_primary'],
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              getIconData('plus'),
              size: s(24.0),
              color: colors['brand_primary'],
            ),
            onPressed: () => _showFeedDialog(context, ref, null),
            tooltip: 'Add Feed',
          ),
        ],
      ),
      body: feedsAsync.when(
        data: (feedsList) {
          if (feedsList.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    getIconData('feeds'),
                    size: s(64.0),
                    color: colors['content_secondary'],
                  ),
                  SizedBox(height: s(16.0)),
                  Text(
                    'No feeds added yet.',
                    style: TextStyle(
                      fontSize: s(18.0),
                      color: colors['content_primary'],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: s(8.0)),
                  Text(
                    'Tap the + button to add a new OPDS feed.',
                    style: TextStyle(
                      fontSize: s(14.0),
                      color: colors['content_secondary'],
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: EdgeInsets.symmetric(horizontal: s(16.0), vertical: s(12.0)),
            itemCount: feedsList.length,
            separatorBuilder: (context, index) => SizedBox(height: s(8.0)),
            itemBuilder: (context, index) {
              final feed = feedsList[index];
              return _buildFeedCard(context, ref, feed, s, colors);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Text(
            'Error loading feeds: $err',
            style: TextStyle(color: colors['status_danger']),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedCard(
    BuildContext context,
    WidgetRef ref,
    Feed feed,
    double Function(double) s,
    Map<String, Color> colors,
  ) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(s(8.0)),
        side: BorderSide(color: colors['card_border']!, width: s(1.0)),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: s(16.0), vertical: s(8.0)),
        leading: Container(
          width: s(48.0),
          height: s(48.0),
          decoration: BoxDecoration(
            color: colors['bg_item_hover'],
            borderRadius: BorderRadius.circular(s(6.0)),
          ),
          child: feed.iconUrl != null && feed.iconUrl!.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(s(6.0)),
                  child: Image.network(
                    feed.iconUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      getIconData('feeds'),
                      color: colors['brand_primary'],
                      size: s(24.0),
                    ),
                  ),
                )
              : Icon(
                  getIconData('feeds'),
                  color: colors['brand_primary'],
                  size: s(24.0),
                ),
        ),
        title: Text(
          feed.name,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: s(16.0),
            color: colors['content_primary'],
          ),
        ),
        subtitle: Text(
          feed.url,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: s(13.0),
            color: colors['content_secondary'],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: AppIcon('settings', size: s(20.0), color: colors['content_secondary']),
              onPressed: () => _showFeedDialog(context, ref, feed),
              tooltip: 'Edit Feed',
            ),
            IconButton(
              icon: AppIcon('action_delete', size: s(20.0), color: colors['status_danger']),
              onPressed: () => _confirmDeleteFeed(context, ref, feed, s, colors),
              tooltip: 'Delete Feed',
            ),
          ],
        ),
        onTap: () async {
          ref.read(settingsProvider.notifier).setLastFeedId(feed.id);
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => FeedBrowserView(feed: feed),
            ),
          );
          if (context.mounted) {
            ref.read(settingsProvider.notifier).setLastFeedId('');
            _logger.fine('[browser] Returned to catalog list.');
          }
        },
      ),
    );
  }

  void _showFeedDialog(BuildContext context, WidgetRef ref, Feed? existingFeed) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: existingFeed?.name ?? '');
    final urlController = TextEditingController(text: existingFeed?.url ?? '');
    final usernameController = TextEditingController(text: existingFeed?.username ?? '');
    final passwordController = TextEditingController(text: existingFeed?.password ?? '');
    final tokenController = TextEditingController(text: existingFeed?.bearerToken ?? '');
    final apiKeyController = TextEditingController(text: existingFeed?.apiKey ?? '');
    final iconUrlController = TextEditingController(text: existingFeed?.iconUrl ?? '');

    String authType = existingFeed?.authType ?? 'none';
    bool verifySsl = existingFeed?.verifySsl ?? true;
    String pagingMode = existingFeed?.pagingMode ?? 'scrolled';
    bool skipDetailView = existingFeed?.skipDetailView ?? false;

    final theme = ref.read(themeProvider);
    final colors = theme.colors;
    double s(double val) => UIConstants.s(val);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        bool isSaving = false;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: colors['bg_header'],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(s(12.0)),
                side: BorderSide(color: colors['card_border']!, width: s(1.0)),
              ),
              title: Text(
                existingFeed == null ? 'Add OPDS Feed' : 'Edit OPDS Feed',
                style: TextStyle(
                  fontSize: s(18.0),
                  fontWeight: FontWeight.bold,
                  color: colors['content_primary'],
                ),
              ),
              content: SizedBox(
                width: s(450.0),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: nameController,
                          style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                          decoration: _inputDecoration('Feed Name', colors, s),
                          validator: (value) =>
                              (value == null || value.isEmpty) ? 'Please enter a name' : null,
                          enabled: !isSaving,
                        ),
                        SizedBox(height: s(12.0)),
                        TextFormField(
                          controller: urlController,
                          style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                          decoration: _inputDecoration('Feed URL (e.g. http://example.com/opds)', colors, s),
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Please enter a URL';
                            final uri = Uri.tryParse(value);
                            if (uri == null || !uri.hasScheme) return 'Please enter a valid URL';
                            return null;
                          },
                          enabled: !isSaving,
                        ),
                        SizedBox(height: s(12.0)),
                        TextFormField(
                          controller: iconUrlController,
                          style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                          decoration: _inputDecoration('Custom Icon URL (Optional)', colors, s),
                          enabled: !isSaving,
                        ),
                        SizedBox(height: s(16.0)),
                        Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            title: Text(
                              'Advanced Settings',
                              style: TextStyle(
                                fontSize: s(14.0),
                                fontWeight: FontWeight.bold,
                                color: colors['brand_primary'],
                              ),
                            ),
                            children: [
                              DropdownButtonFormField<String>(
                                value: authType,
                                style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                                dropdownColor: colors['bg_header'],
                                decoration: _inputDecoration('Authentication Type', colors, s),
                                items: const [
                                  DropdownMenuItem(value: 'none', child: Text('None')),
                                  DropdownMenuItem(value: 'basic', child: Text('Basic HTTP Auth')),
                                  DropdownMenuItem(value: 'bearer', child: Text('Bearer Token')),
                                  DropdownMenuItem(value: 'apikey', child: Text('API Key')),
                                ],
                                onChanged: isSaving ? null : (value) {
                                  if (value != null) {
                                    setState(() {
                                      authType = value;
                                    });
                                  }
                                },
                              ),
                              if (authType == 'basic') ...[
                                SizedBox(height: s(12.0)),
                                TextFormField(
                                  controller: usernameController,
                                  style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                                  decoration: _inputDecoration('Username', colors, s),
                                  enabled: !isSaving,
                                ),
                                SizedBox(height: s(12.0)),
                                TextFormField(
                                  controller: passwordController,
                                  obscureText: true,
                                  style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                                  decoration: _inputDecoration('Password', colors, s),
                                  enabled: !isSaving,
                                ),
                              ],
                              if (authType == 'bearer') ...[
                                SizedBox(height: s(12.0)),
                                TextFormField(
                                  controller: tokenController,
                                  style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                                  decoration: _inputDecoration('Bearer Token', colors, s),
                                  enabled: !isSaving,
                                ),
                              ],
                              if (authType == 'apikey') ...[
                                SizedBox(height: s(12.0)),
                                TextFormField(
                                  controller: apiKeyController,
                                  style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                                  decoration: _inputDecoration('API Key / Header Token', colors, s),
                                  enabled: !isSaving,
                                ),
                              ],
                              SizedBox(height: s(12.0)),
                              DropdownButtonFormField<String>(
                                value: pagingMode,
                                style: TextStyle(color: colors['content_primary'], fontSize: s(14.0)),
                                dropdownColor: colors['bg_header'],
                                decoration: _inputDecoration('OPDS Paging Style', colors, s),
                                items: const [
                                  DropdownMenuItem(value: 'scrolled', child: Text('Continuous / Scrolled')),
                                  DropdownMenuItem(value: 'paged', child: Text('Paged Navigation')),
                                ],
                                onChanged: isSaving ? null : (value) {
                                  if (value != null) {
                                    setState(() {
                                      pagingMode = value;
                                    });
                                  }
                                },
                              ),
                              SizedBox(height: s(8.0)),
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                activeColor: colors['brand_primary'],
                                title: Text(
                                  'Verify SSL Certificates',
                                  style: TextStyle(fontSize: s(14.0), color: colors['content_primary']),
                                ),
                                value: verifySsl,
                                onChanged: isSaving ? null : (val) {
                                  if (val != null) {
                                    setState(() {
                                      verifySsl = val;
                                    });
                                  }
                                },
                              ),
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                activeColor: colors['brand_primary'],
                                title: Text(
                                  'Skip View for Leaf Feeds',
                                  style: TextStyle(fontSize: s(14.0), color: colors['content_primary']),
                                ),
                                value: skipDetailView,
                                onChanged: isSaving ? null : (val) {
                                  if (val != null) {
                                    setState(() {
                                      skipDetailView = val;
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: colors['content_secondary'], fontSize: s(14.0)),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colors['brand_primary'],
                    foregroundColor: colors['text_on_accent'],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(s(6.0)),
                    ),
                  ),
                  onPressed: isSaving ? null : () async {
                    if (formKey.currentState!.validate()) {
                      setState(() {
                        isSaving = true;
                      });

                      String? iconUrl = iconUrlController.text.trim();
                      if (iconUrl.isEmpty) {
                        try {
                          final discovered = await IconDiscovery.discoverFeedIcon(urlController.text.trim());
                          if (discovered != null) {
                            iconUrl = discovered;
                          }
                        } catch (e) {
                          // Ignore
                        }
                      }

                      final db = ref.read(databaseProvider);
                      final id = existingFeed?.id ??
                          DateTime.now().toUtc().millisecondsSinceEpoch.toString();

                      final companion = FeedsCompanion(
                        id: drift.Value(id),
                        name: drift.Value(nameController.text.trim()),
                        url: drift.Value(urlController.text.trim()),
                        authType: drift.Value(authType),
                        username: drift.Value(usernameController.text.isEmpty
                            ? null
                            : usernameController.text.trim()),
                        password: drift.Value(passwordController.text.isEmpty
                            ? null
                            : passwordController.text.trim()),
                        bearerToken: drift.Value(tokenController.text.isEmpty
                            ? null
                            : tokenController.text.trim()),
                        apiKey: drift.Value(apiKeyController.text.isEmpty
                            ? null
                            : apiKeyController.text.trim()),
                        iconUrl: drift.Value((iconUrl?.isEmpty ?? true)
                            ? null
                            : iconUrl),
                        verifySsl: drift.Value(verifySsl),
                        pagingMode: drift.Value(pagingMode),
                        skipDetailView: drift.Value(skipDetailView),
                      );

                      await db.upsertFeed(companion);
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    }
                  },
                  child: isSaving
                      ? SizedBox(
                          width: s(14.0),
                          height: s(14.0),
                          child: const CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          existingFeed == null ? 'Add' : 'Save',
                          style: TextStyle(fontSize: s(14.0), fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteFeed(
    BuildContext context,
    WidgetRef ref,
    Feed feed,
    double Function(double) s,
    Map<String, Color> colors,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: colors['bg_header'],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(s(12.0)),
            side: BorderSide(color: colors['card_border']!, width: s(1.0)),
          ),
          title: Text(
            'Delete Feed',
            style: TextStyle(
              fontSize: s(18.0),
              fontWeight: FontWeight.bold,
              color: colors['content_primary'],
            ),
          ),
          content: Text(
            'Are you sure you want to delete the feed "${feed.name}"?',
            style: TextStyle(
              fontSize: s(14.0),
              color: colors['content_primary'],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(color: colors['content_secondary'], fontSize: s(14.0)),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: colors['status_danger'],
                foregroundColor: colors['text_on_accent'],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(s(6.0)),
                ),
              ),
              onPressed: () async {
                final db = ref.read(databaseProvider);
                await db.deleteFeed(feed.id);
                if (context.mounted) {
                  Navigator.pop(context);
                }
              },
              child: Text(
                'Delete',
                style: TextStyle(fontSize: s(14.0), fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  InputDecoration _inputDecoration(String labelText, Map<String, Color> colors, double Function(double) s) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: TextStyle(color: colors['content_secondary'], fontSize: s(14.0)),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: colors['layout_divider']!, width: s(1.0)),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: colors['brand_primary']!, width: s(2.0)),
      ),
      errorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: colors['status_danger']!, width: s(1.0)),
      ),
      focusedErrorBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: colors['status_danger']!, width: s(2.0)),
      ),
    );
  }
}
