class SearchHistoryEntry {
  const SearchHistoryEntry({
    required this.id,
    required this.query,
    required this.searchScope,
    this.versionFilter,
    this.bookId,
    required this.resultCount,
    required this.createdAt,
  });

  final int id;
  final String query;
  final String searchScope;
  final String? versionFilter;
  final int? bookId;
  final int resultCount;
  final DateTime createdAt;
}
