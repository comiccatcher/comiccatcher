// TV mode: add comics from another device. While this screen is open the
// app serves a page for sending comic files (data/setup/upload_server.dart);
// the screen shows its address and a QR code of it, and lists the files as
// they are added (each starts a scan). Leaving the screen stops the server.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../data/platform/television.dart';
import '../../data/providers.dart';
import '../../data/setup/page_server.dart';
import '../../data/setup/upload_server.dart';
import '../../l10n/l10n.dart';
import '../components/book_card.dart' show kAppIconAsset;
import '../components/page_address.dart';
import '../keys/view_help.dart';
import '../style/header_theme.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

class TvUploadScreen extends ConsumerStatefulWidget {
  /// The device's address shown for the page (it is served on every
  /// network the device is on); null with no network. The loopback
  /// address in tests.
  final Future<String?> Function() host;

  /// The name the device goes by, for the page.
  final Future<String?> Function() name;

  const TvUploadScreen({super.key, this.host = lanAddress, this.name = deviceName});

  @override
  ConsumerState<TvUploadScreen> createState() => _TvUploadScreenState();
}

class _TvUploadScreenState extends ConsumerState<TvUploadScreen> {
  late final UploadServer _server;
  StreamSubscription<Upload>? _uploads;

  /// The page's address; null while starting or with no network.
  String? _address;
  bool _started = false;

  /// The files added, newest first.
  final List<Upload> _added = [];

  @override
  void initState() {
    super.initState();
    _server = UploadServer(
      store: () => ref.read(libraryStoreProvider),
      staging: Directory(p.join(Directory.systemTemp.path, kUploadStagingFolder)),
    );
    _uploads = _server.uploads.listen((upload) {
      // Mid-scan, the scan runs again after.
      ref.read(scanStateProvider.notifier).scan();
      if (mounted) setState(() => _added.insert(0, upload));
    });
    unawaited(_start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The page in the app's language (not the phone's).
    _server.l10n = context.l10n;
  }

  Future<void> _start() async {
    final host = await widget.host();
    _server.deviceName = await widget.name();
    _server.logo = await rootBundle.load(kAppIconAsset).then((b) => b.buffer.asUint8List(), onError: (Object _) => null);
    if (host != null) await _server.start();
    if (!mounted) return;
    setState(() {
      _started = true;
      _address = host == null ? null : _server.address(host);
    });
  }

  @override
  void dispose() {
    unawaited(_uploads?.cancel());
    unawaited(_server.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = ref.watch(themeProvider).colors;
    double s(double v) => UIConstants.s(v);
    final text = TextStyle(color: colors['content_primary'], fontSize: s(16));
    final address = _address;
    return ViewHelp(
      title: l.tvUploadTitle,
      // Esc: as the remote's Back.
      onBack: () => Navigator.of(context).maybePop(),
      child: Scaffold(
        backgroundColor: colors['bg_main'],
        appBar: AppBar(title: Text(l.tvUploadTitle, style: TextStyle(fontSize: headerTitleSize(context)))),
        body: Padding(
          padding: EdgeInsets.all(s(kTvSetupGap)),
          child: !_started
              ? Text(l.tvSetupStarting, style: text)
              : address == null
                  ? Text(l.tvSetupNoNetwork, style: text)
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      PageAddress(address: address, note: l.tvUploadAbout, colors: colors),
                      if (_added.isNotEmpty) ...[
                        SizedBox(height: s(kTvSetupGap)),
                        Text(l.tvUploadAdded, style: text.copyWith(fontWeight: FontWeight.bold)),
                        SizedBox(height: s(kTvSetupGap / 3)),
                        Expanded(
                          child: ListView(
                            key: const Key('upload-added'),
                            children: [
                              for (final upload in _added)
                                Padding(
                                  padding: EdgeInsets.symmetric(vertical: s(2)),
                                  child: Text(upload.savedAs, style: text),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ]),
        ),
      ),
    );
  }
}
