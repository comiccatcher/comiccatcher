import 'package:comiccatcher_flutter/ui/components/see_all_button.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("Python's label: the total only when known and larger than shown", () {
    expect(seeAllLabel(null), 'See All');
    expect(seeAllLabel(0), 'See All');
    expect(seeAllLabel(42), 'See All (42)');
    expect(seeAllLabel(42, shown: 8), 'See All (42)');
    expect(seeAllLabel(8, shown: 8), 'See All');
  });
}
