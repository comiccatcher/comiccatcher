import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import 'package:path/path.dart' as p;
import '../../data/providers.dart';
import '../../data/local/database.dart';
import '../../data/local/archive_reader.dart';
import '../style/ui_constants.dart';
import '../style/theme_manager.dart';

class ComicReaderView extends ConsumerStatefulWidget {
  final Comic comic;

  const ComicReaderView({super.key, required this.comic});

  @override
  ConsumerState<ComicReaderView> createState() => _ComicReaderViewState();
}

class _ComicReaderViewState extends ConsumerState<ComicReaderView> {
  late PageController _pageController;
  int _currentIndex = 0;
  bool _showControls = true;
  bool _rtlMode = false;
  List<String> _pageNames = [];
  bool _isLoadingPages = true;

  final Map<int, Uint8List> _pageCache = {};
  final Set<int> _loadingPages = {};

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.comic.currentPage;
    _pageController = PageController(initialPage: _currentIndex);
    
    // Hide status bar for fullscreen reading
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _initPages();
  }

  @override
  void dispose() {
    // Restore system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _initPages() async {
    setState(() {
      _isLoadingPages = true;
    });

    final pages = await ArchiveReader.listPages(widget.comic.filePath);
    if (mounted) {
      setState(() {
        _pageNames = pages;
        _isLoadingPages = false;
      });
      if (pages.isNotEmpty) {
        _preloadPages(_currentIndex);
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
      if (pageIdx < 0 || pageIdx >= _pageNames.length) continue;
      if (_pageCache.containsKey(pageIdx) || _loadingPages.contains(pageIdx)) continue;

      _loadingPages.add(pageIdx);
      _loadPageBytes(pageIdx);
    }
  }

  Future<void> _loadPageBytes(int pageIdx) async {
    try {
      final bytes = await ArchiveReader.readPageBytes(widget.comic.filePath, _pageNames[pageIdx]);
      if (bytes != null && mounted) {
        setState(() {
          _pageCache[pageIdx] = bytes;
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

  Future<void> _updateProgress(int pageIndex) async {
    final db = ref.read(databaseProvider);
    db.updateComicProgress(widget.comic.id, pageIndex, DateTime.now().millisecondsSinceEpoch.toDouble());
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
    _preloadPages(index);
    _updateProgress(index);
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
  }

  void _jumpToPage(int index) {
    if (index >= 0 && index < _pageNames.length) {
      _pageController.jumpToPage(index);
      _onPageChanged(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(themeProvider);
    final colors = theme.colors;
    double s(double val) => UIConstants.s(val);

    final title = widget.comic.title ?? p.basenameWithoutExtension(widget.comic.filePath);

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
          if (_isLoadingPages)
            const Center(child: CircularProgressIndicator())
          else if (_pageNames.isEmpty)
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
                itemCount: _pageNames.length,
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
                    if (_pageNames.isNotEmpty) ...[
                      SizedBox(height: s(2.0)),
                      Text(
                        'Page ${_currentIndex + 1} of ${_pageNames.length}',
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
          if (_showControls && _pageNames.isNotEmpty)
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
                              max: (_pageNames.length - 1).toDouble(),
                              onChanged: (val) {
                                _jumpToPage(val.toInt());
                              },
                            ),
                          ),
                        ),
                        Text(
                          '${_pageNames.length}',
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
