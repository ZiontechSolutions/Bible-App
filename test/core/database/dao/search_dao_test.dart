import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bible_app/core/database/app_database.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await database.close();
  });

  test('adds and retrieves search history', () async {
    await database.searchDao.addSearch(
      query: 'faith',
      searchScope: 'whole_bible',
      versionFilter: 'KJV',
      resultCount: 120,
    );

    final results = await database.searchDao.getRecent();

    expect(results, hasLength(1));
    expect(results.first.query, 'faith');
    expect(results.first.searchScope, 'whole_bible');
    expect(results.first.versionFilter, 'KJV');
    expect(results.first.resultCount, 120);
  });

  test('supports book-specific search history', () async {
    await database.searchDao.addSearch(
      query: 'faith',
      searchScope: 'book',
      versionFilter: 'KJV',
      bookId: 45,
      resultCount: 12,
    );

    final results = await database.searchDao.getRecent();

    expect(results.first.bookId, 45);
  });

  test('deletes individual search history item', () async {
    final id = await database.searchDao.addSearch(
      query: 'grace',
      searchScope: 'whole_bible',
      resultCount: 50,
    );

    await database.searchDao.deleteSearch(id);

    final results = await database.searchDao.getRecent();

    expect(results, isEmpty);
  });

  test('clears search history', () async {
    await database.searchDao.addSearch(
      query: 'faith',
      searchScope: 'whole_bible',
    );

    await database.searchDao.addSearch(
      query: 'hope',
      searchScope: 'whole_bible',
    );

    await database.searchDao.clearHistory();

    final results = await database.searchDao.getRecent();

    expect(results, isEmpty);
  });

  test('respects recent search limit', () async {
    for (var i = 0; i < 10; i++) {
      await database.searchDao.addSearch(
        query: 'query $i',
        searchScope: 'whole_bible',
      );
    }

    final results = await database.searchDao.getRecent(limit: 5);

    expect(results, hasLength(5));
  });
}
