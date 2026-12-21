import 'package:comiccatcher_flutter/ui/feed/browse_trail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("Python browser_title: the title, with ' | subtitle' when given", () {
    expect(browserTitleOf('Home', null), 'Home');
    expect(browserTitleOf('Home', ''), 'Home');
    expect(browserTitleOf('Home', 'Everything'), 'Home | Everything');
    expect(browserTitleOf(null, null), '');
  });

  test('Python update_header: nothing appended when it would repeat the name', () {
    expect(headerDetail('My Server', 'All Books'), 'All Books');
    expect(headerDetail('My Server', 'My Server'), isNull);
    expect(headerDetail('My Server', ''), isNull);
    expect(facetCrumbTitle('Sort', 'Date'), 'Sort:Date');
  });
}
