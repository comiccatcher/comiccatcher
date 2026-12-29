// TV mode: set up catalogs from another device. While this screen is open
// the app serves a setup page (data/setup/setup_server.dart); the screen
// shows its address and a QR code of it, and asks before each change sent
// from it is saved. Leaving the screen stops the server.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/l10n.dart';
import '../../data/images/image_providers.dart';
import '../../data/providers.dart';
import '../../data/platform/television.dart';
import '../../data/setup/setup_server.dart';
import '../components/book_card.dart' show kAppIconAsset;
import '../keys/view_help.dart';
import '../style/header_theme.dart';
import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

/// Sizes (before UI scaling).
const double kTvSetupQrSize = 220;
const double kTvSetupGap = 24;
const double kTvSetupAddressSize = 22;

/// How a change sent from the page reads on the TV.
String setupChangeQuestion(AppLocalizations l, SetupChange change) => switch (change) {
      SetupSave(:final draft, existing: null) => l.tvSetupAdd(draft.name, draft.url),
      SetupSave(:final draft, :final existing?) => existing.name == draft.name
          ? l.tvSetupSave(draft.name)
          : l.tvSetupSaveRenamed(existing.name, draft.name),
      SetupDelete(:final feed) => l.tvSetupDelete(feed.name),
    };

class TvSetupScreen extends ConsumerStatefulWidget {
  /// The device's address shown for the page (it is served on every
  /// network the device is on); null with no network. The loopback
  /// address in tests.
  final Future<String?> Function() host;

  /// The name the device goes by, for the page.
  final Future<String?> Function() name;

  const TvSetupScreen({super.key, this.host = lanAddress, this.name = deviceName});

  @override
  ConsumerState<TvSetupScreen> createState() => _TvSetupScreenState();
}

class _TvSetupScreenState extends ConsumerState<TvSetupScreen> {
  late final SetupServer _server;
  StreamSubscription<PendingChange>? _changes;

  /// The page's address; null while starting or with no network.
  String? _address;
  bool _started = false;

  /// Changes waiting for an answer, oldest first: the first is asked.
  final List<PendingChange> _waiting = [];
  final FocusNode _accept = FocusNode(debugLabel: 'setup accept');

  @override
  void initState() {
    super.initState();
    _server = SetupServer(db: ref.read(databaseProvider), icons: ref.read(feedIconStoreProvider));
    _changes = _server.changes.listen(_onChange);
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

  void _onChange(PendingChange change) {
    setState(() => _waiting.add(change));
    // Given up on by the page (it waited too long): off the list.
    unawaited(change.decision.then((_) {
      if (mounted) setState(() => _waiting.remove(change));
    }));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _waiting.isNotEmpty) _accept.requestFocus();
    });
  }

  void _answer(bool yes) {
    if (_waiting.isEmpty) return;
    final change = _waiting.first;
    yes ? change.accept() : change.reject();
    setState(() => _waiting.remove(change));
    if (_waiting.isNotEmpty) _accept.requestFocus();
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    unawaited(_server.stop());
    _accept.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(themeProvider).colors;
    double s(double v) => UIConstants.s(v);
    final text = TextStyle(color: colors['content_primary'], fontSize: s(16));
    final address = _address;
    return ViewHelp(
      title: context.l10n.tvSetupTitle,
      // Esc: as the remote's Back (the PopScope below decides).
      onBack: () => Navigator.of(context).maybePop(),
      child: PopScope(
      // Back while a change is asked rejects it; otherwise it leaves.
      canPop: _waiting.isEmpty,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _answer(false);
      },
      child: Scaffold(
        backgroundColor: colors['bg_main'],
        appBar: AppBar(title: Text(context.l10n.tvSetupTitle, style: TextStyle(fontSize: headerTitleSize(context)))),
        body: Padding(
          padding: EdgeInsets.all(s(kTvSetupGap)),
          child: !_started
              ? Text(context.l10n.tvSetupStarting, style: text)
              : address == null
                  ? Text(context.l10n.tvSetupNoNetwork, style: text)
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        // Dark on light, as scanners expect.
                        ColoredBox(
                          color: Colors.white,
                          child: QrImageView(data: address, size: s(kTvSetupQrSize), backgroundColor: Colors.white),
                        ),
                        SizedBox(width: s(kTvSetupGap)),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(context.l10n.tvSetupHowTo, style: text),
                            SizedBox(height: s(kTvSetupGap / 2)),
                            SelectableText(address,
                                key: const Key('setup-address'),
                                style: text.copyWith(
                                    fontSize: s(kTvSetupAddressSize), fontWeight: FontWeight.bold, color: colors['brand_primary'])),
                            SizedBox(height: s(kTvSetupGap)),
                            Text(context.l10n.tvSetupUnencrypted, style: text.copyWith(color: colors['content_secondary'])),
                          ]),
                        ),
                      ]),
                      if (_waiting.isNotEmpty) ...[
                        SizedBox(height: s(kTvSetupGap)),
                        _question(_waiting.first, colors, text, s),
                      ],
                    ]),
        ),
      ),
    ));
  }

  Widget _question(PendingChange change, Map<String, Color> colors, TextStyle text, double Function(double) s) => Card(
        key: const Key('setup-question'),
        child: Padding(
          padding: EdgeInsets.all(s(kTvSetupGap / 2)),
          child: Row(children: [
            Expanded(child: Text(setupChangeQuestion(context.l10n, change.change), style: text)),
            SizedBox(width: s(kTvSetupGap / 2)),
            FilledButton(focusNode: _accept, onPressed: () => _answer(true), child: Text(context.l10n.tvSetupAccept)),
            SizedBox(width: s(kTvSetupGap / 2)),
            OutlinedButton(onPressed: () => _answer(false), child: Text(context.l10n.tvSetupReject)),
          ]),
        ),
      );
}
