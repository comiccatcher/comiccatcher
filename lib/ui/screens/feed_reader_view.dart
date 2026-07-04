import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/models/opds.dart';
import '../../data/api/progression_sync.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';

class FeedReaderView extends ConsumerStatefulWidget {
  final Publication publication;
  final Feed feed;
  final String? manifestUrl;

  const FeedReaderView({
    super.key,
    required this.publication,
    required this.feed,
    this.manifestUrl,
  });

  @override
  ConsumerState<FeedReaderView> createState() => _FeedReaderViewState();
}

class _FeedReaderViewState extends ConsumerState<FeedReaderView> {
  late PageController _pageController;
  int _currentIndex = 0;
  bool _showControls = true;
  bool _rtlMode = false;
  List<Link> _readingOrder = [];
  bool _isLoading = true;
  String? _errorMessage;

  late ProgressionSync _progressionSync;
  String? _progressionUrl;
  String? _progressionRel;

  final Map<int, Uint8List> _pageCache = {};
  final Set<int> _loadingPages = {};
  final Dio _dio = Dio();

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    
    // Hide status bar for fullscreen reading
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    final settings = ref.read(settingsProvider);
    _progressionSync = ProgressionSync(_dio, settings.deviceId);

    _setupSslVerification(_dio, widget.feed.verifySsl);

    _initReader();
  }

  @override
  void dispose() {
    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pageController.dispose();
    _progressionSync.dispose();
    _dio.close();
    super.dispose();
  }

  void _setupSslVerification(Dio dio, bool verifySsl) {
    final adapter = dio.httpClientAdapter;
    if (adapter is IOHttpClientAdapter) {
      adapter.createHttpClient = () {
        final client = HttpClient();
        if (!verifySsl) {
          client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
        }
        return client;
      };
    }
  }

  Map<String, String> _getHeaders() {
    final Map<String, String> headers = {};
    final f = widget.feed;
    if (f.authType == 'basic' && f.username != null && f.password != null) {
      final creds = '${f.username}:${f.password}';
      final base64Creds = base64.encode(utf8.encode(creds));
      headers['Authorization'] = 'Basic $base64Creds';
    } else if (f.authType == 'bearer' && f.bearerToken != null) {
      headers['Authorization'] = 'Bearer ${f.bearerToken}';
    } else if (f.authType == 'apikey' && f.apiKey != null) {
      headers['X-API-Key'] = f.apiKey!;
    }
    return headers;
  }

  String _urlJoin(String base, String relative) {
    if (relative.startsWith('http://') || relative.startsWith('https://')) {
      return relative;
    }
    try {
      final baseUri = Uri.parse(base);
      var resolved = baseUri.resolve(relative).toString();
      resolved = resolved.replaceAll('%7B', '{').replaceAll('%7D', '}');
      return resolved;
    } catch (_) {
      return relative;
    }
  }

  MapEntry<String, String>? _discoverProgressionUrl(List<Link>? links) {
    if (links == null) return null;
    const progRels = {
      'http://opds-spec.org/rel/progression',
      'http://opds-spec.org/progression',
      'http://readium.org/rel/progression',
      'http://readium.org/progression',
      'http://librarysimplified.org/terms/rel/state',
      'http://www.cantook.com/api/progression',
    };
    for (final link in links) {
      final rel = link.rel;
      if (rel is String) {
        if (progRels.contains(rel)) {
          return MapEntry(link.href ?? '', rel);
        }
      } else if (rel is List) {
        for (final r in rel) {
          if (progRels.contains(r.toString())) {
            return MapEntry(link.href ?? '', r.toString());
          }
        }
      }
    }
    return null;
  }

  Future<void> _initReader() async {
    try {
      // 1. Resolve reading order (either local or fetch from manifest)
      if (widget.publication.readingOrder != null && widget.publication.readingOrder!.isNotEmpty) {
        _readingOrder = widget.publication.readingOrder!;
      } else if (widget.manifestUrl != null && widget.manifestUrl!.isNotEmpty) {
        final headers = _getHeaders();
        final response = await _dio.get<dynamic>(
          widget.manifestUrl!,
          options: Options(headers: headers, responseType: ResponseType.json),
        );

        final manifestData = response.data;
        if (manifestData is Map<String, dynamic>) {
          if (manifestData.containsKey('readingOrder')) {
            final roList = manifestData['readingOrder'];
            if (roList is List) {
              _readingOrder = roList.map((x) => Link.fromJson(x as Map<String, dynamic>)).toList();
            }
          }
          if (manifestData.containsKey('links')) {
            final linksList = manifestData['links'];
            if (linksList is List) {
              final parsedLinks = linksList.map((x) => Link.fromJson(x as Map<String, dynamic>)).toList();
              final manifestProgInfo = _discoverProgressionUrl(parsedLinks);
              if (manifestProgInfo != null) {
                _progressionUrl = _urlJoin(widget.feed.url, manifestProgInfo.key);
                _progressionRel = manifestProgInfo.value;
              }
            }
          }
        }
      }

      if (_readingOrder.isEmpty) {
        if (mounted) {
          setState(() {
            _errorMessage = 'No pages found in manifest.';
            _isLoading = false;
          });
        }
        return;
      }

      // 2. Discover progression URL if not already done
      if (_progressionUrl == null) {
        final pubProgInfo = _discoverProgressionUrl(widget.publication.links);
        if (pubProgInfo != null) {
          _progressionUrl = _urlJoin(widget.feed.url, pubProgInfo.key);
          _progressionRel = pubProgInfo.value;
        }
      }

      // 3. Retrieve progression from server
      if (_progressionUrl != null) {
        final progData = await _progressionSync.getProgression(_progressionUrl!, _getHeaders());
        if (progData != null) {
          final locations = ProgressionSync.extractLocations(progData);
          final position = locations.value;
          final fraction = locations.key;
          if (position != null && position > 0) {
            _currentIndex = position - 1;
          } else if (fraction != null) {
            _currentIndex = (fraction * _readingOrder.length).toInt();
          }
          _currentIndex = _currentIndex.clamp(0, _readingOrder.length - 1);
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _pageController = PageController(initialPage: _currentIndex);
        _preloadPages(_currentIndex);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load reader: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _preloadPages(int currentIndex) {
    final pagesToLoad = [
      currentIndex,
      currentIndex + 1,
      currentIndex + 2,
      currentIndex - 1,
    ];

    // Clear distant pages from cache
    _pageCache.removeWhere((key, value) => (key - currentIndex).abs() > 4);

    for (final pageIdx in pagesToLoad) {
      if (pageIdx < 0 || pageIdx >= _readingOrder.length) continue;
      if (_pageCache.containsKey(pageIdx) || _loadingPages.contains(pageIdx)) continue;

      _loadingPages.add(pageIdx);
      _loadPageBytes(pageIdx);
    }
  }

  Future<void> _loadPageBytes(int pageIdx) async {
    try {
      final link = _readingOrder[pageIdx];
      final url = _urlJoin(widget.feed.url, link.href ?? '');
      
      final response = await _dio.get<Uint8List>(
        url,
        options: Options(
          headers: _getHeaders(),
          responseType: ResponseType.bytes,
        ),
      );

      if (response.data != null && mounted) {
        setState(() {
          _pageCache[pageIdx] = response.data!;
          _loadingPages.remove(pageIdx);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingPages.remove(pageIdx);
        });
      }
    }
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
    _preloadPages(index);

    if (_progressionUrl != null && _readingOrder.isNotEmpty) {
      final item = _readingOrder[index];
      final pct = index == _readingOrder.length - 1 ? 1.0 : index / _readingOrder.length;
      _progressionSync.updateProgression(
        endpoint: _progressionUrl!,
        headers: _getHeaders(),
        fraction: pct,
        title: item.title ?? 'Page ${index + 1}',
        href: item.href,
        position: index + 1,
        contentType: item.type ?? 'image/jpeg',
        rel: _progressionRel,
      );
    }
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
  }

  void _jumpToPage(int index) {
    if (index >= 0 && index < _readingOrder.length) {
      _pageController.jumpToPage(index);
      _onPageChanged(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    double s(double val) => UIConstants.s(val);

    final title = widget.publication.metadata?.title ?? 'Unknown Book';

    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        const SingleActivator(LogicalKeyboardKey.escape): const EscapeIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          EscapeIntent: CallbackAction<EscapeIntent>(
            onInvoke: (intent) {
              Navigator.of(context).pop();
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            backgroundColor: Colors.black,
            body: Stack(
        children: [
          // Reader Engine Area
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_errorMessage != null)
            Center(
              child: Padding(
                padding: EdgeInsets.all(s(24.0)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: s(48.0), color: colors['status_danger']),
                    SizedBox(height: s(16.0)),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: s(16.0)),
                    ),
                    SizedBox(height: s(24.0)),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors['brand_primary'],
                        foregroundColor: colors['text_on_accent'],
                      ),
                      onPressed: () {
                        setState(() {
                          _isLoading = true;
                          _errorMessage = null;
                        });
                        _initReader();
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (_readingOrder.isEmpty)
            Center(
              child: Text(
                'No pages found in comic.',
                style: TextStyle(color: Colors.white, fontSize: s(16.0)),
              ),
            )
          else
            GestureDetector(
              onTapUp: (details) {
                final width = MediaQuery.of(context).size.width;
                final dx = details.localPosition.dx;
                // If tapped on left 35%: go back
                if (dx < width * 0.35) {
                  if (_rtlMode) {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                    );
                  } else {
                    _pageController.previousPage(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                    );
                  }
                } 
                // If tapped on right 35%: go forward
                else if (dx > width * 0.65) {
                  if (_rtlMode) {
                    _pageController.previousPage(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                    );
                  } else {
                    _pageController.nextPage(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeInOut,
                    );
                  }
                } 
                // Middle 30%: toggle controls
                else {
                  _toggleControls();
                }
              },
              child: PageView.builder(
                controller: _pageController,
                itemCount: _readingOrder.length,
                reverse: _rtlMode,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  final bytes = _pageCache[index];
                  if (bytes == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  return InteractiveViewer(
                    maxScale: 4.0,
                    minScale: 1.0,
                    child: Center(
                      child: Image.memory(
                        bytes,
                        fit: BoxFit.contain,
                      ),
                    ),
                  );
                },
              ),
            ),

          // Header Overlay controls
          if (_showControls)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AppBar(
                backgroundColor: Colors.black87,
                foregroundColor: Colors.white,
                elevation: 0,
                leading: IconButton(
                  icon: AppIcon('back', size: s(24.0)),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: s(16.0),
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (_readingOrder.isNotEmpty) ...[
                      SizedBox(height: s(2.0)),
                      Text(
                        'Page ${_currentIndex + 1} of ${_readingOrder.length}',
                        style: TextStyle(fontSize: s(12.0), color: Colors.grey[400]),
                      ),
                    ],
                  ],
                ),
                actions: [
                  IconButton(
                    icon: Icon(
                      Icons.swap_horiz,
                      color: _rtlMode ? colors['brand_primary'] : Colors.white,
                      size: s(24.0),
                    ),
                    onPressed: () {
                      setState(() {
                        _rtlMode = !_rtlMode;
                      });
                      // Re-initialize page controller to keep alignment
                      _pageController = PageController(initialPage: _currentIndex);
                    },
                    tooltip: 'Toggle Manga Mode (RTL)',
                  ),
                ],
              ),
            ),

          // Bottom Slider controls
          if (_showControls && _readingOrder.isNotEmpty)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                color: Colors.black87,
                padding: EdgeInsets.symmetric(horizontal: s(16.0), vertical: s(20.0)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          '1',
                          style: TextStyle(color: Colors.white, fontSize: s(12.0)),
                        ),
                        Expanded(
                          child: SliderTheme(
                            data: SliderThemeData(
                              activeTrackColor: colors['brand_primary'],
                              inactiveTrackColor: Colors.grey[700],
                              thumbColor: colors['brand_primary'],
                              trackHeight: s(4.0),
                              thumbShape: RoundSliderThumbShape(enabledThumbRadius: s(8.0)),
                            ),
                            child: Slider(
                              value: _currentIndex.toDouble(),
                              min: 0,
                              max: (_readingOrder.length - 1).toDouble(),
                              onChanged: (val) {
                                _jumpToPage(val.toInt());
                              },
                            ),
                          ),
                        ),
                        Text(
                          '${_readingOrder.length}',
                          style: TextStyle(color: Colors.white, fontSize: s(12.0)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ))));
  }
}
