import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:comiccatcher_flutter/data/api/opds_parser.dart';
import 'package:comiccatcher_flutter/data/api/opds_client.dart';

// Custom HttpClientAdapter for mocking Dio responses without extra packages
class MockAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  MockAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

const String kMockXmlFeed = '''<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xmlns:opensearch="http://a9.com/-/spec/opensearch/1.1/" xmlns:pse="http://vaemendis.net/opds-pse/ns">
  <id>feed-id</id>
  <title>⭘ My Feed Title</title>
  <subtitle>Feed Subtitle</subtitle>
  <author>
    <name>John Doe</name>
  </author>
  <link rel="search" type="application/opensearchdescription+xml" href="http://example.com/search.xml"/>
  <entry>
    <title>◔ Comic Book #1</title>
    <id>entry-id-1</id>
    <updated>2026-06-12T00:00:00Z</updated>
    <summary type="html">Summary content</summary>
    <link rel="http://opds-spec.org/acquisition" href="http://example.com/comic1.cbz" type="application/x-cbz" length="12345"/>
    <link rel="http://vaemendis.net/opds-pse/stream" href="http://example.com/stream/{pageNumber}" type="image/jpeg" count="5"/>
  </entry>
  <entry>
    <title>Folder 1</title>
    <id>folder-id</id>
    <link rel="subsection" href="http://example.com/folder1" type="application/atom+xml;profile=opds-catalog"/>
  </entry>
</feed>''';

const String kMockOsdd = '''<?xml version="1.0" encoding="UTF-8"?>
<OpenSearchDescription xmlns="http://a9.com/-/spec/opensearch/1.1/">
  <ShortName>Search</ShortName>
  <Url type="application/atom+xml" template="http://example.com/search?q={searchTerms}"/>
</OpenSearchDescription>''';

const String kMockJsonFeed = '''{
  "metadata": {
    "title": "OPDS 2.0 Feed"
  },
  "links": [
    {"rel": "self", "href": "http://example.com/opds2", "type": "application/opds+json"}
  ],
  "publications": [
    {
      "metadata": {
        "title": "Super Hero Comic",
        "artist": [
          {"name": "Jack Kirby", "role": "coverartist"},
          {"name": "Stan Lee"}
        ],
        "belongsTo": {
          "series": "Fantastic Four"
        }
      },
      "links": [
        {"rel": "self", "href": "http://example.com/pub1"}
      ]
    }
  ]
}''';

void main() {
  group('OPDS 1.2 XML Parser Tests', () {
    test('Correctly parses feed metadata and strips Kavita progress icons', () {
      final feed = OPDSParser.parseOPDS12(kMockXmlFeed, 'http://example.com/feed.xml');

      expect(feed.metadata, isNotNull);
      expect(feed.metadata!.title, equals('My Feed Title'));
      expect(feed.metadata!.subtitle, equals('Feed Subtitle'));
      expect(feed.metadata!.identifier, equals('feed-id'));
      expect(feed.metadata!.authors, isNotNull);
      expect(feed.metadata!.authors!.first.name, equals('John Doe'));
      expect(feed.metadata!.conformsTo, contains('opds1_2'));
    });

    test('Parses entries and distinguishes between publications and navigation', () {
      final feed = OPDSParser.parseOPDS12(kMockXmlFeed, 'http://example.com/feed.xml');
      
      // Publications
      expect(feed.publications, isNotNull);
      expect(feed.publications!.length, equals(1));
      final pub = feed.publications!.first;
      expect(pub.metadata!.title, equals('Comic Book #1'));
      expect(pub.metadata!.description, equals('Summary content'));
      expect(pub.metadata!.numberOfPages, equals(5));
      expect(pub.links, isNotNull);
      expect(pub.links!.first.size, equals(12345));

      // Reading order template expansion
      expect(pub.readingOrder, isNotNull);
      expect(pub.readingOrder!.length, equals(5));
      expect(pub.readingOrder![0].href, equals('http://example.com/stream/0'));
      expect(pub.readingOrder![4].href, equals('http://example.com/stream/4'));

      // Navigation
      expect(feed.navigation, isNotNull);
      expect(feed.navigation!.length, equals(1));
      final nav = feed.navigation!.first;
      expect(nav.title, equals('Folder 1'));
      expect(nav.href, equals('http://example.com/folder1'));
    });
  });

  group('OPDS 2.0 JSON Parser Tests', () {
    test('Parses JSON feed mapping to unified models', () {
      final jsonMap = json.decode(kMockJsonFeed) as Map<String, dynamic>;
      final feed = OPDSParser.parseOPDS2(jsonMap, 'http://example.com/opds2');

      expect(feed.metadata!.title, equals('OPDS 2.0 Feed'));
      expect(feed.links.first.href, equals('http://example.com/opds2'));

      expect(feed.publications, isNotNull);
      expect(feed.publications!.length, equals(1));
      final pub = feed.publications!.first;
      expect(pub.metadata!.title, equals('Super Hero Comic'));
      expect(pub.metadata!.belongsTo!.series!.first.name, equals('Fantastic Four'));
    });

    test('Conflates cover artists and standardizes contributors', () {
      final jsonMap = json.decode(kMockJsonFeed) as Map<String, dynamic>;
      final feed = OPDSParser.parseOPDS2(jsonMap, 'http://example.com/opds2');
      final pub = feed.publications!.first;

      // Stan Lee should remain as artist
      expect(pub.metadata!.artists, isNotNull);
      expect(pub.metadata!.artists!.length, equals(1));
      expect(pub.metadata!.artists!.first.name, equals('Stan Lee'));

      // Jack Kirby has role coverartist, so he should be moved to coverArtists
      expect(pub.metadata!.coverArtists, isNotNull);
      expect(pub.metadata!.coverArtists!.length, equals(1));
      expect(pub.metadata!.coverArtists!.first.name, equals('Jack Kirby'));
    });
  });

  group('OPDSClient E2E and OSDD Resolution Tests', () {
    test('Eagerly resolves OpenSearch templates', () async {
      final dio = Dio();
      
      // Setup mock adapter to return XML feed for feed fetch, and OSDD xml for OSDD fetch
      dio.httpClientAdapter = MockAdapter((options) async {
        if (options.path.endsWith('feed.xml')) {
          return ResponseBody.fromString(
            kMockXmlFeed,
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType], // force test JSON/XML fallback path
            },
          );
        } else if (options.path.endsWith('search.xml')) {
          return ResponseBody.fromString(
            kMockOsdd,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/xml'],
            },
          );
        }
        return ResponseBody.fromString('', 404);
      });

      final client = OPDSClient(dio: dio);
      final feed = await client.getFeed('http://example.com/feed.xml');

      // The parsed feed should contain the resolved search template link
      expect(feed.links.length, equals(2));
      
      final searchLink = feed.links.firstWhere((l) => l.templated == true);
      expect(searchLink.rel, equals('search'));
      expect(searchLink.href, equals('http://example.com/search?q={searchTerms}'));
      expect(searchLink.type, equals('application/atom+xml'));
    });
  });
}
