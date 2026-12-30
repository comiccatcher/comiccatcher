import 'package:comiccatcher_flutter/ui/components/app_icon.dart';
import 'package:comiccatcher_flutter/ui/feed/browse_trail.dart';
import 'package:comiccatcher_flutter/ui/style/theme_manager.dart';
import 'package:material_ui/material_ui.dart';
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

  testWidgets('Python breadcrumb colours: icons in the text colour; the current title bold in the accent; the rest secondary', (tester) async {
    final colors = AppTheme.fromName('dark').colors;
    Route<void> route() => MaterialPageRoute(builder: (_) => const SizedBox());
    for (final current in [0, 1]) {
      final crumbs = [
        Crumb(title: 'Home', route: route()),
        if (current == 1) Crumb(title: 'Series', icon: 'folder', route: route()),
      ];
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: BreadcrumbBar(crumbs: crumbs, colors: colors))));
      for (final icon in tester.widgetList<AppIcon>(find.byType(AppIcon))) {
        expect(icon.color, colors['content_primary'], reason: '${icon.name} (current $current)');
      }
      final title = tester.widget<Text>(find.text(current == 0 ? 'Home' : 'Series'));
      expect(title.style?.color, colors['brand_primary']);
      expect(title.style?.fontWeight, FontWeight.bold);
    }
  });
}
