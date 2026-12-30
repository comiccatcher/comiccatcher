// The licence page's own additions: the bundled icons' licences.
import 'package:comiccatcher_flutter/ui/licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("the icons' licences (Feather's MIT, Lucide's ISC) are listed, under the icon sets' names", () async {
    registerBundledLicenses();
    final entries = await LicenseRegistry.licenses.where((e) => e.packages.contains(kIconLicensePackages.first)).toList();
    expect(entries, hasLength(1));
    expect(entries.single.packages, kIconLicensePackages);
    final text = entries.single.paragraphs.map((p) => p.text).join('\n');
    expect(text, contains('Cole Bemis'));
    expect(text, contains('Lucide Icons and Contributors'));
  });
}
