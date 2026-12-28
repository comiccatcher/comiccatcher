import 'package:comiccatcher_flutter/core/platform/ui_scale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('steps by a tenth without drifting, within Python\'s limits', () {
    var v = kUiScaleDefault;
    for (var i = 0; i < 7; i++) {
      v = stepUiScale(v, 1);
    }
    expect(v, 1.7);
    for (var i = 0; i < 30; i++) {
      v = stepUiScale(v, 1);
    }
    expect(v, kUiScaleMax);
    for (var i = 0; i < 40; i++) {
      v = stepUiScale(v, -1);
    }
    expect(v, kUiScaleMin);
  });

  test("TV mode: the setting times the window's height over 540, within the limits; off TV just the setting", () {
    expect(effectiveUiScale(1, tv: true, windowHeight: 540), 1, reason: "Android TV's own height");
    expect(effectiveUiScale(1, tv: true, windowHeight: 1080), 2, reason: 'a 1080p window at single density');
    expect(effectiveUiScale(1.5, tv: true, windowHeight: 720), closeTo(2, 1e-9), reason: 'the setting fine-tunes it');
    expect(effectiveUiScale(1, tv: true, windowHeight: 2160), kUiScaleMax);
    expect(effectiveUiScale(1, tv: true, windowHeight: 100), kUiScaleMin);
    expect(effectiveUiScale(1.2, tv: false, windowHeight: 1080), 1.2);
    expect(effectiveUiScale(1.2, tv: true, windowHeight: 0), 1.2, reason: 'no window yet');
  });

  test('saved values are made safe', () {
    expect(clampUiScale(null), kUiScaleDefault);
    expect(clampUiScale(double.nan), kUiScaleDefault);
    expect(clampUiScale(9), kUiScaleMax);
    expect(clampUiScale(1.2345), 1.2);
    expect(uiScaleLabel(1.2), '120 %');
  });
}
