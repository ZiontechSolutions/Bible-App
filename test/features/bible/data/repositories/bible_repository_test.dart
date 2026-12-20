import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:bible_app/core/database/bible_database/bible_database_service.dart';
import 'package:bible_app/features/bible/data/repositories/bible_repository.dart';

class FakePathProviderPlatform extends PathProviderPlatform {
  FakePathProviderPlatform(this.supportDirectory);

  final String supportDirectory;

  @override
  Future<String?> getApplicationSupportPath() async {
    return supportDirectory;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BibleDatabaseService databaseService;
  late BibleRepository repository;
  late PathProviderPlatform originalPathProviderPlatform;
  late Directory testSupportDirectory;

  setUp(() async {
    databaseService = BibleDatabaseService.instance;

    originalPathProviderPlatform = PathProviderPlatform.instance;

    testSupportDirectory = await Directory.systemTemp.createTemp(
      'bible_app_repository_test_',
    );

    PathProviderPlatform.instance = FakePathProviderPlatform(
      testSupportDirectory.path,
    );

    await databaseService.initialize();

    repository = BibleRepository(database: databaseService);
  });

  tearDown(() async {
    await databaseService.close();

    PathProviderPlatform.instance = originalPathProviderPlatform;

    if (await testSupportDirectory.exists()) {
      await testSupportDirectory.delete(recursive: true);
    }
  });

  group('BibleRepository', () {
    test('returns both Bible versions', () async {
      final versions = await repository.getVersions();

      expect(versions.length, 2);

      expect(versions[0].code, 'KJV');
      expect(versions[0].language, 'en');
      expect(versions[0].isDefault, isTrue);

      expect(versions[1].code, 'SWA');
      expect(versions[1].language, 'sw');
      expect(versions[1].isDefault, isFalse);
    });

    test('returns the default version', () async {
      final version = await repository.getDefaultVersion();

      expect(version, isNotNull);
      expect(version!.code, 'KJV');
      expect(version.isDefault, isTrue);
    });

    test('returns all 66 books in canonical order', () async {
      final books = await repository.getBooks();

      expect(books.length, 66);

      expect(books.first.id, 1);
      expect(books.first.canonicalNumber, 1);
      expect(books.first.englishName, 'Genesis');
      expect(books.first.swahiliName, 'Mwanzo');
      expect(books.first.isOldTestament, isTrue);

      expect(books.last.id, 66);
      expect(books.last.canonicalNumber, 66);
      expect(books.last.englishName, 'Revelation');
      expect(books.last.swahiliName, 'Ufunuo');
      expect(books.last.isNewTestament, isTrue);
    });

    test('returns Old Testament books', () async {
      final books = await repository.getBooksByTestament('OT');

      expect(books, isNotEmpty);
      expect(books.every((book) => book.isOldTestament), isTrue);
      expect(books.every((book) => book.isNewTestament), isFalse);

      expect(books.first.englishName, 'Genesis');
      expect(books.last.englishName, 'Malachi');
    });

    test('returns New Testament books', () async {
      final books = await repository.getBooksByTestament('NT');

      expect(books, isNotEmpty);
      expect(books.every((book) => book.isNewTestament), isTrue);

      expect(books.first.englishName, 'Matthew');
      expect(books.last.englishName, 'Revelation');
    });

    test('finds Genesis by database ID', () async {
      final book = await repository.getBook(1);

      expect(book, isNotNull);
      expect(book!.englishName, 'Genesis');
      expect(book.swahiliName, 'Mwanzo');
    });

    test('finds Revelation by canonical number', () async {
      final book = await repository.getBookByCanonicalNumber(66);

      expect(book, isNotNull);
      expect(book!.englishName, 'Revelation');
      expect(book.swahiliName, 'Ufunuo');
    });

    test('returns Genesis chapters dynamically', () async {
      final chapters = await repository.getChapters(1);

      expect(chapters.length, 50);
      expect(chapters.first.chapterNumber, 1);
      expect(chapters.first.verseCount, 31);
      expect(chapters.last.chapterNumber, 50);
    });

    test('returns Genesis chapter 1', () async {
      final chapter = await repository.getChapter(1, 1);

      expect(chapter, isNotNull);
      expect(chapter!.bookId, 1);
      expect(chapter.chapterNumber, 1);
      expect(chapter.verseCount, 31);
    });

    test('returns KJV Genesis 1 verses', () async {
      final verses = await repository.getVerses(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
      );

      expect(verses.length, 31);

      expect(verses.first.verseNumber, 1);
      expect(
        verses.first.text,
        'In the beginning God created the heaven and the earth.',
      );

      expect(verses.last.verseNumber, 31);
    });

    test('returns Swahili Genesis 1 verses', () async {
      final verses = await repository.getVerses(
        versionId: 2,
        bookId: 1,
        chapterNumber: 1,
      );

      expect(verses.length, 31);
      expect(verses.first.versionId, 2);
      expect(verses.first.verseNumber, 1);
      expect(verses.first.text, isNotEmpty);
    });

    test('returns a specific verse', () async {
      final verse = await repository.getVerse(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 1,
      );

      expect(verse, isNotNull);
      expect(verse!.versionId, 1);
      expect(verse.bookId, 1);
      expect(verse.chapterNumber, 1);
      expect(verse.verseNumber, 1);
      expect(
        verse.text,
        'In the beginning God created the heaven and the earth.',
      );
    });

    test('returns no verse for an invalid reference', () async {
      final verse = await repository.getVerse(
        versionId: 1,
        bookId: 1,
        chapterNumber: 1,
        verseNumber: 999,
      );

      expect(verse, isNull);
    });

    test('returns parallel verses from KJV and Swahili', () async {
      final verses = await repository.getParallelVerses(
        versionIds: [1, 2],
        bookId: 1,
        chapterNumber: 1,
      );

      expect(verses.length, 62);

      final kjvVerses = verses.where((verse) => verse.versionId == 1).toList();

      final swahiliVerses = verses
          .where((verse) => verse.versionId == 2)
          .toList();

      expect(kjvVerses.length, 31);
      expect(swahiliVerses.length, 31);

      expect(kjvVerses.first.verseNumber, 1);
      expect(swahiliVerses.first.verseNumber, 1);
    });

    test(
      'returns empty parallel results when no versions are supplied',
      () async {
        final verses = await repository.getParallelVerses(
          versionIds: [],
          bookId: 1,
          chapterNumber: 1,
        );

        expect(verses, isEmpty);
      },
    );

    test('searches the Bible using FTS5', () async {
      final results = await repository.search('beginning');

      expect(results, isNotEmpty);

      expect(
        results.any(
          (verse) =>
              verse.bookId == 1 &&
              verse.chapterNumber == 1 &&
              verse.verseNumber == 1 &&
              verse.versionId == 1,
        ),
        isTrue,
      );
    });

    test('search can be restricted to KJV', () async {
      final results = await repository.search('beginning', versionId: 1);

      expect(results, isNotEmpty);
      expect(results.every((verse) => verse.versionId == 1), isTrue);
    });

    test('search can be restricted to a book', () async {
      final results = await repository.search('beginning', bookId: 1);

      expect(results, isNotEmpty);
      expect(results.every((verse) => verse.bookId == 1), isTrue);
    });

    test('search can be restricted to the Old Testament', () async {
      final results = await repository.search('God', testament: 'OT');

      expect(results, isNotEmpty);
      expect(results.every((verse) => verse.bookId <= 39), isTrue);
    });

    test('empty search query returns no results', () async {
      final results = await repository.search('   ');

      expect(results, isEmpty);
    });

    test('search respects the result limit', () async {
      final results = await repository.search('God', limit: 5);

      expect(results.length, lessThanOrEqualTo(5));
    });
  });
}
