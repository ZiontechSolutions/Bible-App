import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/features/bible/domain/models/bible_book.dart';

void main() {
  group('BibleBook', () {
    test('creates Genesis correctly', () {
      const book = BibleBook(
        id: 1,
        canonicalNumber: 1,
        englishName: 'Genesis',
        swahiliName: 'Mwanzo',
        testament: 'OT',
      );

      expect(book.id, 1);
      expect(book.canonicalNumber, 1);
      expect(book.englishName, 'Genesis');
      expect(book.swahiliName, 'Mwanzo');
      expect(book.testament, 'OT');
    });

    test('identifies Old Testament books', () {
      const book = BibleBook(
        id: 1,
        canonicalNumber: 1,
        englishName: 'Genesis',
        swahiliName: 'Mwanzo',
        testament: 'OT',
      );

      expect(book.isOldTestament, isTrue);
      expect(book.isNewTestament, isFalse);
    });

    test('identifies New Testament books', () {
      const book = BibleBook(
        id: 66,
        canonicalNumber: 66,
        englishName: 'Revelation',
        swahiliName: 'Ufunuo',
        testament: 'NT',
      );

      expect(book.isOldTestament, isFalse);
      expect(book.isNewTestament, isTrue);
    });

    test('supports value equality', () {
      const first = BibleBook(
        id: 1,
        canonicalNumber: 1,
        englishName: 'Genesis',
        swahiliName: 'Mwanzo',
        testament: 'OT',
      );

      const second = BibleBook(
        id: 1,
        canonicalNumber: 1,
        englishName: 'Genesis',
        swahiliName: 'Mwanzo',
        testament: 'OT',
      );

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
    });
  });
}
