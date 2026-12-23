import 'package:comiccatcher_flutter/core/feed/card_selection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('toggling turns it on; turning it off drops the selection', () {
    final s = CardSelection<String>();
    expect(s.on, isFalse);
    s.toggle('a');
    expect(s.on, isTrue);
    expect(s.items, {'a'});
    s.toggle('a');
    expect(s.on, isTrue, reason: 'unselecting the last keeps select mode');
    expect(s.count, 0);
    s.add('b');
    s.setOn(false);
    expect(s.items, isEmpty);
    s.setOn(true);
    s.add('c');
    s.clearItems();
    expect((s.on, s.count), (true, 0));
  });
}
