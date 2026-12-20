import 'package:bible_app/core/database/dao/search_dao.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/models/search_history_entry.dart' as domain;

class SearchHistoryRepository {
  SearchHistoryRepository(this._dao);

  final SearchDao _dao;

  Future<List<domain.SearchHistoryEntry>> getRecent({int limit = 20}) async {
    final values = await _dao.getRecent(limit: limit);
    return values.map(_map).toList();
  }

  Stream<List<domain.SearchHistoryEntry>> watchRecent({int limit = 20}) {
    return _dao
        .watchRecent(limit: limit)
        .map((values) => values.map(_map).toList());
  }

  Future<void> addSearch({
    required String query,
    required String searchScope,
    String? versionFilter,
    int? bookId,
    int resultCount = 0,
  }) async {
    await _dao.addSearch(
      query: query,
      searchScope: searchScope,
      versionFilter: versionFilter,
      bookId: bookId,
      resultCount: resultCount,
    );
  }

  Future<void> deleteSearch(int id) async {
    await _dao.deleteSearch(id);
  }

  Future<void> clearHistory() async {
    await _dao.clearHistory();
  }

  domain.SearchHistoryEntry _map(SearchHistoryData value) {
    return domain.SearchHistoryEntry(
      id: value.id,
      query: value.query,
      searchScope: value.searchScope,
      versionFilter: value.versionFilter,
      bookId: value.bookId,
      resultCount: value.resultCount,
      createdAt: value.createdAt,
    );
  }
}
