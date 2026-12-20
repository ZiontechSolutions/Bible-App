import 'package:bible_app/core/database/tables/search_tables.dart';
import 'package:drift/drift.dart';

import '../app_database.dart';
part 'search_dao.g.dart';

@DriftAccessor(tables: [SearchHistory])
class SearchDao extends DatabaseAccessor<AppDatabase> with _$SearchDaoMixin {
  SearchDao(super.db);

  Future<List<SearchHistoryData>> getRecent({int limit = 20}) {
    return (select(searchHistory)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])
          ..limit(limit))
        .get();
  }

  Stream<List<SearchHistoryData>> watchRecent({int limit = 20}) {
    return (select(searchHistory)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.createdAt)])
          ..limit(limit))
        .watch();
  }

  Future<int> addSearch({
    required String query,
    required String searchScope,
    String? versionFilter,
    int? bookId,
    int resultCount = 0,
  }) {
    return into(searchHistory).insert(
      SearchHistoryCompanion.insert(
        query: query,
        searchScope: searchScope,
        versionFilter: Value(versionFilter),
        bookId: Value(bookId),
        resultCount: Value(resultCount),
      ),
    );
  }

  Future<int> deleteSearch(int id) {
    return (delete(searchHistory)..where((tbl) => tbl.id.equals(id))).go();
  }

  Future<int> clearHistory() {
    return delete(searchHistory).go();
  }
}
