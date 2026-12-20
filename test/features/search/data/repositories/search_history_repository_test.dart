import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/features/search/data/repositories/search_history_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;
  late SearchHistoryRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = SearchHistoryRepository(database.searchDao);
  });

  tearDown(() async {
    await database.close();
  });

  test('search history entry is stored and mapped', () async {
    await repository.addSearch(
      query: 'creation',
      searchScope: 'whole_bible',
      versionFilter: 'KJV',
      bookId: 1,
      resultCount: 10,
    );

    final results = await repository.getRecent();

    expect(results, hasLength(1));

    final result = results.first;

    expect(result.query, 'creation');
    expect(result.searchScope, 'whole_bible');
    expect(result.versionFilter, 'KJV');
    expect(result.bookId, 1);
    expect(result.resultCount, 10);
  });

  test('recent searches are returned in reverse chronological order', () async {
    await repository.addSearch(
      query: 'first search',
      searchScope: 'whole_bible',
      resultCount: 1,
    );

    await repository.addSearch(
      query: 'second search',
      searchScope: 'whole_bible',
      resultCount: 2,
    );

    final results = await repository.getRecent();

    expect(results, hasLength(2));
    expect(results[0].query, 'second search');
    expect(results[1].query, 'first search');
  });

  test('recent search limit is respected', () async {
    for (var i = 1; i <= 5; i++) {
      await repository.addSearch(
        query: 'search $i',
        searchScope: 'whole_bible',
        resultCount: i,
      );
    }

    final results = await repository.getRecent(limit: 3);

    expect(results, hasLength(3));
    expect(results[0].query, 'search 5');
    expect(results[1].query, 'search 4');
    expect(results[2].query, 'search 3');
  });

  test('search history entry can be deleted', () async {
    await repository.addSearch(
      query: 'temporary',
      searchScope: 'whole_bible',
      resultCount: 1,
    );

    final results = await repository.getRecent();
    final id = results.first.id;

    await repository.deleteSearch(id);

    expect(await repository.getRecent(), isEmpty);
  });

  test('clearHistory removes all search history', () async {
    await repository.addSearch(
      query: 'Genesis',
      searchScope: 'whole_bible',
      resultCount: 1,
    );

    await repository.addSearch(
      query: 'John',
      searchScope: 'new_testament',
      resultCount: 2,
    );

    await repository.clearHistory();

    expect(await repository.getRecent(), isEmpty);
  });
}
