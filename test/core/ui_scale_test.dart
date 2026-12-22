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

  test('saved values are made safe', () {
    expect(clampUiScale(null), kUiScaleDefault);
    expect(clampUiScale(double.nan), kUiScaleDefault);
    expect(clampUiScale(9), kUiScaleMax);
    expect(clampUiScale(1.2345), 1.2);
    expect(uiScaleLabel(1.2), '120 %');
  });
}
