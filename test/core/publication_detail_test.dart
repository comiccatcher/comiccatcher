import 'package:comiccatcher_flutter/core/feed/publication_detail.dart';
import 'package:comiccatcher_flutter/core/opds/models.dart';
import 'package:flutter_test/flutter_test.dart';

Publication _pub(Map<String, dynamic> json) => Publication.fromJson(json)!;

void main() {
  const base = 'http://s/opds/books';

  test('a publication without a reading order needs its manifest', () {
    expect(needsManifest(_pub({'metadata': {'title': 'A'}})), isTrue);
    expect(needsManifest(_pub({'metadata': {'title': 'A'}, 'readingOrder': []})), isTrue);
    expect(needsManifest(_pub({'metadata': {'title': 'A'}, 'readingOrder': [{'href': 'p1.jpg'}]})), isFalse);
  });

  test("the manifest link: Python's types only, resolved", () {
    Publication withLink(String type) => _pub({'metadata': {'title': 'A'}, 'links': [{'href': 'pubs/1', 'type': type}]});
    expect(manifestUrl(withLink('application/divina+json'), base), 'http://s/opds/pubs/1');
    expect(manifestUrl(withLink('application/opds-publication+json'), base), 'http://s/opds/pubs/1');
    expect(manifestUrl(withLink('application/opds+json'), base), isNull);
  });

  test("a full publication's base is its self link", () {
    final p = _pub({'metadata': {'title': 'A'}, 'links': [{'rel': 'self', 'href': '/m/1'}]});
    expect(selfBaseUrl(p, base), 'http://s/m/1');
    expect(selfBaseUrl(_pub({'metadata': {'title': 'A'}}), base), base);
  });

  test('the manifest keeps what it has and takes what it lacks from the feed', () {
    final feed = _pub({
      'metadata': {'title': 'Feed', 'description': 'Feed text', 'numberOfBytes': 1234},
      'images': [{'href': 'c.jpg'}],
    });
    final merged = mergeManifest(feed, _pub({'metadata': {'title': 'Full', 'description': 'Full text'}}));
    expect(merged.metadata!.title, 'Full');
    expect(merged.toJson()['metadata']['description'], 'Full text');
    expect(merged.toJson()['metadata']['numberOfBytes'], 1234);
    expect(merged.images!.single.href, 'c.jpg');

    final bare = mergeManifest(feed, _pub({'metadata': {'title': 'Full'}}));
    expect(bare.toJson()['metadata']['description'], 'Feed text');
  });

  test("the progression link: Python's detail relations, resolved", () {
    final p = _pub({
      'metadata': {'title': 'A'},
      'links': [{'rel': ['self', 'http://readium.org/rel/progression'], 'href': 'prog'}],
    });
    expect(progressionUrl(p, base), 'http://s/opds/prog');
    expect(progressionUrl(_pub({'metadata': {'title': 'A'}}), base), isNull);
  });
}
