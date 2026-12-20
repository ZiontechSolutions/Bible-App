import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/features/bible/domain/models/bible_verse.dart';

void main() {
  group('BibleVerse', () {
    test('creates Genesis 1:1 correctly', () {
      const verse = BibleVerse(
        id: 1,
        versionId: 1,
        bookId: 1,
        chapterId: 1,
        chapterNumber: 1,
        verseNumber: 1,
        text: 'In the beginning God created the heaven and the earth.',
      );

      expect(verse.id, 1);
      expect(verse.versionId, 1);
      expect(verse.bookId, 1);
      expect(verse.chapterId, 1);
      expect(verse.chapterNumber, 1);
      expect(verse.verseNumber, 1);
      expect(
        verse.text,
        'In the beginning God created the heaven and the earth.',
      );
    });

    test('supports Swahili verses', () {
      const verse = BibleVerse(
        id: 31103,
        versionId: 2,
        bookId: 1,
        chapterId: 1,
        chapterNumber: 1,
        verseNumber: 1,
        text: 'Hapo mwanzo Mungu aliziumba mbingu na nchi.',
      );

      expect(verse.versionId, 2);
      expect(verse.text, contains('mwanzo'));
    });

    test('supports value equality', () {
      const first = BibleVerse(
        id: 1,
        versionId: 1,
        bookId: 1,
        chapterId: 1,
        chapterNumber: 1,
        verseNumber: 1,
        text: 'In the beginning God created the heaven and the earth.',
      );

      const second = BibleVerse(
        id: 1,
        versionId: 1,
        bookId: 1,
        chapterId: 1,
        chapterNumber: 1,
        verseNumber: 1,
        text: 'In the beginning God created the heaven and the earth.',
      );

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
    });

    test('different verses are not equal', () {
      const first = BibleVerse(
        id: 1,
        versionId: 1,
        bookId: 1,
        chapterId: 1,
        chapterNumber: 1,
        verseNumber: 1,
        text: 'In the beginning God created the heaven and the earth.',
      );

      const second = BibleVerse(
        id: 2,
        versionId: 1,
        bookId: 1,
        chapterId: 1,
        chapterNumber: 1,
        verseNumber: 2,
        text: 'And the earth was without form, and void.',
      );

      expect(first, isNot(equals(second)));
    });
  });
}
