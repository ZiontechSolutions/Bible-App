import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/features/bible/domain/models/bible_chapter.dart';

void main() {
  group('BibleChapter', () {
    test('creates Genesis chapter 1 correctly', () {
      const chapter = BibleChapter(
        id: 1,
        bookId: 1,
        chapterNumber: 1,
        verseCount: 31,
      );

      expect(chapter.id, 1);
      expect(chapter.bookId, 1);
      expect(chapter.chapterNumber, 1);
      expect(chapter.verseCount, 31);
    });

    test('preserves the database verse count', () {
      const chapter = BibleChapter(
        id: 1189,
        bookId: 66,
        chapterNumber: 22,
        verseCount: 21,
      );

      expect(chapter.verseCount, 21);
    });

    test('supports value equality', () {
      const first = BibleChapter(
        id: 1,
        bookId: 1,
        chapterNumber: 1,
        verseCount: 31,
      );

      const second = BibleChapter(
        id: 1,
        bookId: 1,
        chapterNumber: 1,
        verseCount: 31,
      );

      expect(first, equals(second));
      expect(first.hashCode, equals(second.hashCode));
    });
  });
}
