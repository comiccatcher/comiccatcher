// The card size: a percentage of the base card, stepped in tenths; the old
// small / medium / large setting carries over.

import 'package:comiccatcher_flutter/core/platform/card_scale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('steps of 10 % between 60 % and 200 %, without drift', () {
    var v = kCardScaleRange.initial;
    for (var i = 0; i < 20; i++) {
      v = kCardScaleRange.stepped(v, 1);
    }
    expect(v, 2.0);
    for (var i = 0; i < 20; i++) {
      v = kCardScaleRange.stepped(v, -1);
    }
    expect(v, 0.6);
  });

  test('a saved scale wins; else the old size; else 100 %', () {
    expect(cardScaleFrom(1.3, 'large'), 1.3);
    expect(cardScaleFrom(null, 'small'), 0.7);
    expect(cardScaleFrom(null, 'medium'), 1.0);
    expect(cardScaleFrom(null, 'large'), 1.4);
    expect(cardScaleFrom(null, null), 1.0);
    expect(cardScaleFrom(null, 'huge'), 1.0);
    expect(cardScaleFrom(5.0, null), 2.0, reason: 'clamped');
  });
}
