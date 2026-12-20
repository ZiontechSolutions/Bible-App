import 'package:bible_app/features/search/domain/services/search_reference_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SearchReferenceParser', () {
    final parser = SearchReferenceParser();

    test('parses full book verse reference', () {
      final result = parser.parse('John 3:16');

      expect(result, isNotNull);
      expect(result!.bookName, 'John');
      expect(result.chapter, 3);
      expect(result.verse, 16);
    });

    test('parses abbreviated reference', () {
      final result = parser.parse('Jn 3:16');

      expect(result, isNotNull);
      expect(result!.bookName, 'John');
      expect(result.chapter, 3);
      expect(result.verse, 16);
    });

    test('parses chapter reference', () {
      final result = parser.parse('Psalm 23');

      expect(result, isNotNull);
      expect(result!.bookName, 'Psalms');
      expect(result.chapter, 23);
      expect(result.verse, isNull);
    });

    test('parses Genesis abbreviation', () {
      final result = parser.parse('Gen 1:1');

      expect(result, isNotNull);
      expect(result!.bookName, 'Genesis');
      expect(result.chapter, 1);
      expect(result.verse, 1);
    });

    test('parses numbered New Testament books', () {
      final result = parser.parse('1 John 3:1');

      expect(result, isNotNull);
      expect(result!.bookName, '1 John');
      expect(result.chapter, 3);
      expect(result.verse, 1);
    });

    test('returns null for ordinary search text', () {
      expect(parser.parse('love God'), isNull);
    });

    test('returns null for invalid chapter', () {
      expect(parser.parse('John 0:1'), isNull);
    });

    test('returns null for unknown book', () {
      expect(parser.parse('Joshuaa 1:1'), isNull);
    });

    test('recognizes book-only searches', () {
      expect(parser.parseBookOnly('Romans'), 'Romans');
      expect(parser.parseBookOnly('Rom'), 'Romans');
    });
  });
}
