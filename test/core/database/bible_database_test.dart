import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'package:bible_app/core/database/bible_database/bible_database_service.dart';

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

  late PathProviderPlatform originalPathProviderPlatform;
  late Directory testSupportDirectory;

  setUp(() async {
    originalPathProviderPlatform = PathProviderPlatform.instance;

    testSupportDirectory = await Directory.systemTemp.createTemp(
      'bible_app_database_test_',
    );

    PathProviderPlatform.instance = FakePathProviderPlatform(
      testSupportDirectory.path,
    );
  });

  tearDown(() async {
    PathProviderPlatform.instance = originalPathProviderPlatform;

    if (await testSupportDirectory.exists()) {
      await testSupportDirectory.delete(recursive: true);
    }
  });

  group('Bible database', () {
    test('initializes and contains the expected Bible data', () async {
      final service = BibleDatabaseService.instance;

      await service.initialize();

      final database = service.database;

      expect(database.isOpen, isTrue);

      final versions = await database.query('''
          SELECT
            id,
            code,
            name,
            language,
            is_default
          FROM bible_versions
          ORDER BY id
          ''');

      expect(versions.length, 2);
      expect(versions[0]['code'], 'KJV');
      expect(versions[1]['code'], 'SWA');

      final books = await database.query('''
          SELECT
            id,
            canonical_number,
            english_name,
            swahili_name,
            testament
          FROM books
          ORDER BY canonical_number
          ''');

      expect(books.length, 66);
      expect(books.first['english_name'], 'Genesis');
      expect(books.first['swahili_name'], 'Mwanzo');
      expect(books.last['english_name'], 'Revelation');

      final chapterCount = await database.querySingle('''
          SELECT COUNT(*) AS count
          FROM chapters
          ''');

      expect(chapterCount?['count'], 1189);

      final verseCount = await database.querySingle('''
          SELECT COUNT(*) AS count
          FROM verses
          ''');

      expect(verseCount?['count'], 62204);

      final kjvVerseCount = await database.querySingle(
        '''
          SELECT COUNT(*) AS count
          FROM verses
          WHERE version_id = ?
          ''',
        [1],
      );

      expect(kjvVerseCount?['count'], 31102);

      final swahiliVerseCount = await database.querySingle(
        '''
          SELECT COUNT(*) AS count
          FROM verses
          WHERE version_id = ?
          ''',
        [2],
      );

      expect(swahiliVerseCount?['count'], 31102);

      final genesisOneOne = await database.querySingle(
        '''
          SELECT
            version_id,
            book_id,
            chapter_number,
            verse_number,
            text
          FROM verses
          WHERE version_id = ?
            AND book_id = ?
            AND chapter_number = ?
            AND verse_number = ?
          ''',
        [1, 1, 1, 1],
      );

      expect(
        genesisOneOne?['text'],
        'In the beginning God created the heaven and the earth.',
      );

      final ftsResults = await database.query(
        '''
          SELECT
            version_id,
            book_id,
            chapter_number,
            verse_number,
            text
          FROM verses_fts
          WHERE verses_fts MATCH ?
          LIMIT 10
          ''',
        ['beginning'],
      );

      expect(ftsResults, isNotEmpty);

      await service.close();

      expect(service.isInitialized, isFalse);
    });
  });
}
