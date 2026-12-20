// Parity tests: core/opds/models.dart parsing against the pydantic models'
// dumps of the same raw feeds.

import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/golden.dart';

void main() {
  group('OPDSFeed parses like the pydantic models', () {
    for (final name in listReconcilerCases()) {
      test(name, () {
        final data = loadGoldenJson('reconciler/$name.json') as Map<String, dynamic>;
        final raw = loadGoldenJson('reconciler/${data['raw']}') as Map<String, dynamic>;
        expect(OPDSFeed.fromJson(raw).toJson(), equals(data['parsed']));
      });
    }
  });

  group('opds_model edge cases', () {
    final golden = loadGoldenFunction('opds_model');
    for (var i = 0; i < golden.cases.length; i++) {
      final c = golden.cases[i];
      test('case $i ${c.input}', () {
        final json = c.input['json'] as Map<String, dynamic>;
        final dumped = switch (c.input['model']) {
          'Metadata' => Metadata.fromJson(json)!.toJson(),
          'Link' => Link.fromJson(json)!.toJson(),
          'Publication' => Publication.fromJson(json)!.toJson(),
          'BelongsTo' => BelongsTo.fromJson(json)!.toJson(),
          _ => throw ArgumentError(c.input['model']),
        };
        expect(dumped, equals(c.output));
      });
    }
  });

  group('normalisation', () {
    test('contributor field accepts a string, an object, or a list', () {
      final m = Metadata.fromJson({
        'author': 'A',
        'editor': {'name': 'E', 'role': 'x'},
        'inker': ['I1', {'name': 'I2'}],
        'colorist': {'title': 'Titled'},
        'letterer': {'role': 'nameless'},
      })!;
      expect(m[ContributorRole.author]!.map((c) => c.name), ['A']);
      expect(m[ContributorRole.editor]!.single.role, 'x');
      expect(m[ContributorRole.inker]!.map((c) => c.name), ['I1', 'I2']);
      expect(m[ContributorRole.colorist]!.single.name, 'Titled');
      expect(m[ContributorRole.letterer]!.single.name, "{'role': 'nameless'}");
    });

    test('aliases cover_artist and penciller are accepted', () {
      final m = Metadata.fromJson({'cover_artist': 'C', 'penciller': 'P'})!;
      expect(m[ContributorRole.coverArtist]!.single.name, 'C');
      expect(m[ContributorRole.penciler]!.single.name, 'P');
      expect(m.extras, isEmpty);
    });

    test('artists with role CoverArtist move to coverArtist', () {
      final m = Metadata.fromJson({
        'artist': [
          {'name': 'A', 'role': 'CoverArtist'},
          {'name': 'B'},
        ],
        'coverArtist': 'C',
      })!;
      expect(m[ContributorRole.artist]!.map((c) => c.name), ['B']);
      expect(m[ContributorRole.coverArtist]!.map((c) => c.name), ['C', 'A']);
    });

    test('belongsTo accepts a bare series name and single entries', () {
      expect(BelongsTo.fromJson('Saga')!.series!.single.name, 'Saga');
      final b = BelongsTo.fromJson({
        'series': {'name': 'Saga', 'position': 3},
        'collection': ['Image'],
      })!;
      expect(b.series!.single.position, 3.0);
      expect(b.collection!.single.name, 'Image');
    });

    test('publication identifier prefers top-level id', () {
      expect(Publication.fromJson({'id': 'urn:x', 'metadata': {'identifier': 'm'}})!.identifier, 'urn:x');
      expect(Publication.fromJson({'metadata': {'identifier': 'm'}})!.identifier, 'm');
      expect(Publication.fromJson({})!.identifier, '');
    });

    test('isDivina from conformsTo or image reading order', () {
      expect(Publication.fromJson({'metadata': {'conformsTo': 'https://readium.org/webpub-manifest/profiles/divina'}})!.isDivina, isTrue);
      expect(Publication.fromJson({'readingOrder': [{'href': 'p1', 'type': 'image/jpeg'}]})!.isDivina, isTrue);
      expect(Publication.fromJson({'readingOrder': [{'href': 'c1', 'type': 'text/html'}]})!.isDivina, isFalse);
    });
  });
}
