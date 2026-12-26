// Settings > Debug > Input diagnostics: what the pointer devices send, as
// it arrives, for finding out how a trackpad behaves on a machine (real
// pan/zoom gestures, or wheel steps; momentum from the system or not).
//
// port: Python scripts/touchpad_tester.py (the Touchpad Behavior
//       Analyzer) and PORT_SPEC's trackpad research spike. Built into the
//       app so any machine with it can run it; it may grow into a setup
//       wizard (Python ui/components/trackpad_wizard.py) if one is needed.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../style/theme_manager.dart';
import '../style/ui_constants.dart';

const String kInputDiagnosticsTitle = 'Input Diagnostics';
const String kInputDiagnosticsLabel = 'Input diagnostics…';
const String kInputDiagnosticsHint =
    'Scroll, pinch, flick, click or touch in the box. Each event is listed as it arrives.';
const String kCopyLogLabel = 'Copy log';
const String kClearLogLabel = 'Clear';

/// Events kept in the log (newest first).
const int kDiagnosticsLogLength = 5000;

/// Pan/zoom velocity is measured over updates this close together.
const Duration kVelocityWindow = Duration(milliseconds: 100);

/// Decimals shown for distances and scales.
const int _decimals = 1;
const int _scaleDecimals = 3;

/// One logged event.
class InputLogEntry {
  /// Since the screen opened.
  final Duration at;

  /// Event type and device, e.g. "scroll · mouse".
  final String what;

  /// Its values, e.g. "Δ 0.0, 53.3".
  final String detail;

  const InputLogEntry(this.at, this.what, this.detail);

  @override
  String toString() => '${at.inMilliseconds.toString().padLeft(7)} ms  $what  $detail';
}

/// Running counts and the latest gesture values, shown above the log.
class InputSummary {
  final Map<String, int> counts = {};
  Offset panTotal = Offset.zero;
  double scale = 1.0;
  double velocity = 0.0;

  void count(String what) => counts[what] = (counts[what] ?? 0) + 1;
}

String _n(double v) => v.toStringAsFixed(_decimals);
String _xy(Offset o) => '${_n(o.dx)}, ${_n(o.dy)}';

/// The device kind's name, as Flutter reports it.
String deviceName(PointerDeviceKind k) => k.name;

/// [event] as a log line's type and values; null for events not logged
/// (hover moves, which would drown the rest).
(String, String)? describeInputEvent(PointerEvent event) {
  final dev = deviceName(event.kind);
  return switch (event) {
    PointerScrollEvent e => ('scroll · $dev', 'Δ ${_xy(e.scrollDelta)}'),
    PointerScrollInertiaCancelEvent _ => ('scroll inertia cancel · $dev', ''),
    PointerScaleEvent e => ('scale · $dev', '× ${e.scale.toStringAsFixed(_scaleDecimals)}'),
    PointerPanZoomStartEvent _ => ('pan/zoom start · $dev', 'device ${event.device}'),
    PointerPanZoomUpdateEvent e => (
        'pan/zoom · $dev',
        'Δ ${_xy(e.panDelta)}  total ${_xy(e.pan)}  × ${e.scale.toStringAsFixed(_scaleDecimals)}'
            '${e.rotation == 0 ? '' : '  ⟳ ${e.rotation.toStringAsFixed(_scaleDecimals)}'}',
      ),
    PointerPanZoomEndEvent _ => ('pan/zoom end · $dev', ''),
    PointerDownEvent e => ('down · $dev', 'at ${_xy(e.localPosition)}  buttons ${e.buttons}'),
    PointerMoveEvent e => ('drag · $dev', 'Δ ${_xy(e.delta)}'),
    PointerUpEvent _ => ('up · $dev', ''),
    PointerCancelEvent _ => ('cancel · $dev', ''),
    _ => null,
  };
}

class InputDiagnosticsScreen extends ConsumerStatefulWidget {
  const InputDiagnosticsScreen({super.key});

  @override
  ConsumerState<InputDiagnosticsScreen> createState() => _InputDiagnosticsScreenState();
}

class _InputDiagnosticsScreenState extends ConsumerState<InputDiagnosticsScreen> {
  final Stopwatch _clock = Stopwatch()..start();
  final List<InputLogEntry> _log = [];
  InputSummary _summary = InputSummary();
  Duration? _lastPanAt;

  void _record(PointerEvent event) {
    final d = describeInputEvent(event);
    if (d == null) return;
    final now = _clock.elapsed;
    setState(() {
      _summary.count(d.$1);
      if (event is PointerPanZoomStartEvent) {
        _summary
          ..panTotal = Offset.zero
          ..scale = 1.0
          ..velocity = 0.0;
      } else if (event is PointerPanZoomUpdateEvent) {
        _summary
          ..panTotal = event.pan
          ..scale = event.scale;
        final last = _lastPanAt;
        final dt = last == null ? null : now - last;
        if (dt != null && dt > Duration.zero && dt < kVelocityWindow) {
          _summary.velocity = event.panDelta.distance / (dt.inMicroseconds / Duration.microsecondsPerSecond);
        }
        _lastPanAt = now;
      } else if (event is PointerPanZoomEndEvent) {
        _lastPanAt = null;
      }
      _log.insert(0, InputLogEntry(now, d.$1, d.$2));
      if (_log.length > kDiagnosticsLogLength) _log.removeLast();
    });
  }

  void _clear() => setState(() {
        _log.clear();
        _summary = InputSummary();
        _clock.reset();
      });

  Future<void> _copy() async {
    final text = [
      '$kInputDiagnosticsTitle: ${Theme.of(context).platform.name}',
      for (final e in _summary.counts.entries) '${e.key}: ${e.value}',
      '',
      ..._log.reversed.map((e) => e.toString()),
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
  }

  @override
  Widget build(BuildContext context) {
    final colors = ref.watch(themeProvider).colors;
    final s = UIConstants.s;
    final text = TextStyle(color: colors['content_primary'], fontSize: s(13.0));
    final mono = text.copyWith(fontFamily: 'monospace', fontSize: s(12.0));
    final secondary = text.copyWith(color: colors['content_secondary']);
    return Scaffold(
      backgroundColor: colors['bg_main'],
      appBar: AppBar(
        title: const Text(kInputDiagnosticsTitle),
        actions: [
          TextButton(key: const ValueKey('diagnostics-copy'), onPressed: _copy, child: const Text(kCopyLogLabel)),
          TextButton(key: const ValueKey('diagnostics-clear'), onPressed: _clear, child: const Text(kClearLogLabel)),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(s(12.0)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(kInputDiagnosticsHint, style: secondary),
            SizedBox(height: s(8.0)),
            // The test area: every pointer event over it is logged; nothing
            // else reacts.
            Expanded(
              flex: 2,
              child: Listener(
                key: const ValueKey('diagnostics-area'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: _record,
                onPointerMove: _record,
                onPointerUp: _record,
                onPointerCancel: _record,
                onPointerSignal: _record,
                onPointerPanZoomStart: _record,
                onPointerPanZoomUpdate: _record,
                onPointerPanZoomEnd: _record,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors['card_bg'],
                    border: Border.all(color: colors['card_border']!),
                    borderRadius: BorderRadius.circular(s(6.0)),
                  ),
                  child: Center(
                    child: Text(
                      'pan ${_xy(_summary.panTotal)}   zoom × ${_summary.scale.toStringAsFixed(_scaleDecimals)}'
                      '   speed ${_n(_summary.velocity)} px/s',
                      key: const ValueKey('diagnostics-readout'),
                      style: text.copyWith(fontSize: s(16.0)),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: s(8.0)),
            Wrap(
              spacing: s(16.0),
              children: [
                for (final e in _summary.counts.entries) Text('${e.key}: ${e.value}', style: secondary),
              ],
            ),
            SizedBox(height: s(8.0)),
            Expanded(
              flex: 3,
              child: ListView.builder(
                key: const ValueKey('diagnostics-log'),
                itemCount: _log.length,
                itemBuilder: (context, i) => Text(_log[i].toString(), style: mono),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
