import 'package:comiccatcher_flutter/ui/components/see_all_button.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/l10n.dart';

void main() {
  test("Python's label: the total only when known and larger than shown", () {
    expect(seeAllLabel(en, null), 'More');
    expect(seeAllLabel(en, 0), 'More');
    expect(seeAllLabel(en, 42), 'More (42)');
    expect(seeAllLabel(en, 42, shown: 8), 'More (42)');
    expect(seeAllLabel(en, 8, shown: 8), 'More');
  });
}
