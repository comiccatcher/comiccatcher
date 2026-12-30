// A Library section's spacing is the catalog page's: its cards right under
// its header, nothing after them (Python CollapsibleSection, used by both).

import 'package:comiccatcher_flutter/data/providers.dart';
import 'package:comiccatcher_flutter/ui/components/book_card.dart';
import 'package:comiccatcher_flutter/ui/components/card_ribbon.dart';
import 'package:comiccatcher_flutter/ui/components/grouped_section.dart';
import 'package:comiccatcher_flutter/ui/components/section_header.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('expanded: header, then the cards, and nothing else', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final metrics = CardMetrics.of(1.0, showLabels: true);
    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: GroupedSection(
              title: 'Group',
              metrics: metrics,
              itemCount: 3,
              itemBuilder: (_, _) => const SizedBox.expand(),
            ),
          ),
        ),
      ),
    ));
    final section = tester.getRect(find.byType(GroupedSection));
    final header = tester.getRect(find.byType(SectionHeaderRow));
    final ribbon = tester.getRect(find.byType(CardRibbon));
    expect(ribbon.top, header.bottom);
    expect(section.bottom, ribbon.bottom);
  });
}
