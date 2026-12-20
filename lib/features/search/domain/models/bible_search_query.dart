enum BibleSearchScope { wholeBible, oldTestament, newTestament, currentBook }

enum BibleSearchTranslation { kjv, swahili, both }

enum BibleSearchType { word, multipleWords, phrase, book, reference }

class BibleSearchQuery {
  const BibleSearchQuery({
    required this.query,
    this.scope = BibleSearchScope.wholeBible,
    this.translation = BibleSearchTranslation.both,
    this.searchType,
    this.currentBookId,
    this.limit = 100,
  });

  final String query;
  final BibleSearchScope scope;
  final BibleSearchTranslation translation;
  final BibleSearchType? searchType;
  final int? currentBookId;
  final int limit;

  BibleSearchQuery copyWith({
    String? query,
    BibleSearchScope? scope,
    BibleSearchTranslation? translation,
    BibleSearchType? searchType,
    int? currentBookId,
    int? limit,
  }) {
    return BibleSearchQuery(
      query: query ?? this.query,
      scope: scope ?? this.scope,
      translation: translation ?? this.translation,
      searchType: searchType ?? this.searchType,
      currentBookId: currentBookId ?? this.currentBookId,
      limit: limit ?? this.limit,
    );
  }
}

extension BibleSearchScopeLabel on BibleSearchScope {
  String get label {
    switch (this) {
      case BibleSearchScope.wholeBible:
        return 'Whole Bible';
      case BibleSearchScope.oldTestament:
        return 'Old Testament';
      case BibleSearchScope.newTestament:
        return 'New Testament';
      case BibleSearchScope.currentBook:
        return 'Current Book';
    }
  }
}

extension BibleSearchTranslationLabel on BibleSearchTranslation {
  String get label {
    switch (this) {
      case BibleSearchTranslation.kjv:
        return 'KJV';
      case BibleSearchTranslation.swahili:
        return 'Swahili';
      case BibleSearchTranslation.both:
        return 'Both';
    }
  }
}
