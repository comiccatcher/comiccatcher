import 'dart:async';

import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/feed/connection_test.dart';
import '../../data/feed/feed_icon_discovery.dart';
import '../../data/images/image_providers.dart';
import '../../data/opds/opds_http.dart';
import '../components/connection_test_dialog.dart';
import '../feed/feed_icon.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';
import '../feed/feed_space.dart';
import '../components/tab_navigator.dart';
import '../window_title.dart' show kCatalogsSection;
import '../../utils/logger.dart';
import '../keys/view_help.dart';
import '../style/header_theme.dart';
import '../components/downloads_button.dart';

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
          MaterialPageRoute(builder: (context) => FeedSpace(feed: feed)),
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
    return TabNavigator(
      section: kCatalogsSection,
      navigatorKey: _navigatorKey,
      first: (context) => const FeedsListScreen(),
    );
  }
}

class FeedsListScreen extends ConsumerWidget {
  const FeedsListScreen({super.key});

  /// Python FeedListView get_help_popover_*: no keys of its own yet.
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ViewHelp(title: 'Feed Selection Controls', child: _buildView(context, ref));

  Widget _buildView(BuildContext context, WidgetRef ref) {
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
            fontSize: headerTitleSize(context),
            fontWeight: FontWeight.bold,
            color: colors['content_primary'],
          ),
        ),
        actions: [
          const DownloadsButton(),
          IconButton(
            icon: Icon(
              getIconData('plus'),
              size: headerIconSize(context, 24.0),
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
        // Python feed_list.py: the catalog's icon at FEED_ICON_SIZE_LARGE.
        leading: FeedIcon(feed: feed, size: UIConstants.feedIconSizeLarge),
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
              builder: (context) => FeedSpace(feed: feed),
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
        bool isTesting = false;
        return StatefulBuilder(
          builder: (context, setState) {
            String? field(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
            // The settings as entered (Python builds a temporary profile).
            FeedAuth enteredAuth() => FeedAuth(
                  authType: authType,
                  username: field(usernameController),
                  password: field(passwordController),
                  bearerToken: field(tokenController),
                  apiKey: field(apiKeyController),
                  verifySsl: verifySsl,
                );
            // Python test_connection / _run_connection_test.
            Future<void> testConnection() async {
              if (!formKey.currentState!.validate()) return;
              setState(() => isTesting = true);
              final auth = enteredAuth();
              final dio = createOpdsDio(auth);
              try {
                final result = await testFeedConnection(dio, urlController.text.trim());
                final icon = result.icon;
                if (icon != null) await ref.read(coverCacheProvider(auth)).store(icon.url, icon.bytes);
                if (context.mounted) await showConnectionTestResult(context, result, colors);
              } finally {
                dio.close();
                if (context.mounted) setState(() => isTesting = false);
              }
            }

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
              // Python: Test Connection on the left, Cancel and Save on the right.
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                TextButton.icon(
                  key: const ValueKey('test-connection'),
                  onPressed: isSaving || isTesting ? null : testConnection,
                  icon: AppIcon('refresh', size: s(18.0), color: colors['brand_primary']),
                  label: Text(
                    isTesting ? 'Testing...' : 'Test Connection',
                    style: TextStyle(color: colors['brand_primary'], fontSize: s(14.0)),
                  ),
                ),
                Row(mainAxisSize: MainAxisSize.min, children: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.pop(context),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: colors['content_secondary'], fontSize: s(14.0)),
                  ),
                ),
                SizedBox(width: s(8.0)),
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
                        // Kept until the search below finds another.
                        iconUrl: drift.Value(existingFeed?.iconUrl),
                        verifySsl: drift.Value(verifySsl),
                        pagingMode: drift.Value(pagingMode),
                        skipDetailView: drift.Value(skipDetailView),
                      );

                      await db.upsertFeed(companion);
                      // Python _discover_and_save_icon: look for the icon
                      // again on every save, in the background.
                      final saved = await db.getFeedById(id);
                      if (saved != null) {
                        final auth = FeedAuth.fromFeed(saved);
                        final dio = createOpdsDio(auth);
                        unawaited(discoverAndSaveFeedIcon(
                          feed: saved,
                          dio: dio,
                          db: db,
                          cache: ref.read(coverCacheProvider(auth)),
                        ).whenComplete(dio.close));
                      }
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
                ]),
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
