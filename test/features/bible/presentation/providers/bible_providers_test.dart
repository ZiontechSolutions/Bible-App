import 'package:bible_app/features/bible/presentation/providers/bible_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/features/bible/presentation/providers/bible_selection.dart';

void main() {
  group('BibleSelection', () {
    test('creates a KJV selection', () {
      const selection = BibleSelection(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
      );

      expect(selection.versionId, 1);
      expect(selection.bookId, 1);
      expect(selection.chapterNumber, 1);
      expect(selection.displayMode, BibleDisplayMode.kjv);
    });

    test('copyWith changes only requested values', () {
      const selection = BibleSelection(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
      );

      final updated = selection.copyWith(
        bookId: 43,
        chapterNumber: 3,
        displayMode: BibleDisplayMode.swahili,
      );

      expect(updated.versionId, 1);
      expect(updated.bookId, 43);
      expect(updated.chapterNumber, 3);
      expect(updated.displayMode, BibleDisplayMode.swahili);
    });

    test('copyWith can change version', () {
      const selection = BibleSelection(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
      );

      final updated = selection.copyWith(versionId: 2);

      expect(updated.versionId, 2);
      expect(updated.bookId, 1);
      expect(updated.chapterNumber, 1);
    });

    test('supports parallel display mode', () {
      const selection = BibleSelection(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        displayMode: BibleDisplayMode.parallel,
      );

      expect(selection.displayMode, BibleDisplayMode.parallel);
    });
  });

  group('BibleChapterReference', () {
    test('equal references are equal', () {
      const first = BibleChapterReference(bookId: 1, chapterNumber: 1);

      const second = BibleChapterReference(bookId: 1, chapterNumber: 1);

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });

    test('different references are not equal', () {
      const first = BibleChapterReference(bookId: 1, chapterNumber: 1);

      const second = BibleChapterReference(bookId: 1, chapterNumber: 2);

      expect(first, isNot(second));
    });
  });

  group('BibleVerseReference', () {
    test('equal references are equal', () {
      const first = BibleVerseReference(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
      );

      const second = BibleVerseReference(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
      );

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });
  });

  group('BibleSpecificVerseReference', () {
    test('equal references are equal', () {
      const first = BibleSpecificVerseReference(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 1,
      );

      const second = BibleSpecificVerseReference(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 1,
      );

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });

    test('different verses are not equal', () {
      const first = BibleSpecificVerseReference(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 1,
      );

      const second = BibleSpecificVerseReference(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 2,
      );

      expect(first, isNot(second));
    });
  });

  group('ParallelBibleReference', () {
    test('references with the same versions are equal', () {
      const first = ParallelBibleReference(
        versionIds: [1, 2],
        bookId: 1,
        chapterNumber: 1,
      );

      const second = ParallelBibleReference(
        versionIds: [1, 2],
        bookId: 1,
        chapterNumber: 1,
      );

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });

    test('references with different versions are not equal', () {
      const first = ParallelBibleReference(
        versionIds: [1],
        bookId: 1,
        chapterNumber: 1,
      );

      const second = ParallelBibleReference(
        versionIds: [2],
        bookId: 1,
        chapterNumber: 1,
      );

      expect(first, isNot(second));
    });
  });
}
