import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bible/presentation/providers/bible_reader_provider.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../data/services/bible_search_service.dart';
import '../../domain/models/bible_search_query.dart';
import '../../domain/models/bible_search_result.dart';
import '../../domain/models/search_history_entry.dart';

final recentSearchesProvider =
    StreamProvider.autoDispose<List<SearchHistoryEntry>>(
      (ref) => ref.watch(searchHistoryRepositoryProvider).watchRecent(),
    );

final bibleSearchServiceProvider = Provider<BibleSearchService>((ref) {
  return BibleSearchService();
});

class SearchState {
  const SearchState({
    this.query = '',
    this.scope = BibleSearchScope.wholeBible,
    this.translation = BibleSearchTranslation.both,
    this.results = const [],
    this.totalHits = 0,
    this.isLoading = false,
    this.error,
    this.hasSearched = false,
  });

  final String query;
  final BibleSearchScope scope;
  final BibleSearchTranslation translation;
  final List<BibleSearchResult> results;
  final int totalHits;
  final bool isLoading;
  final String? error;
  final bool hasSearched;

  SearchState copyWith({
    String? query,
    BibleSearchScope? scope,
    BibleSearchTranslation? translation,
    List<BibleSearchResult>? results,
    int? totalHits,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool? hasSearched,
  }) {
    return SearchState(
      query: query ?? this.query,
      scope: scope ?? this.scope,
      translation: translation ?? this.translation,
      results: results ?? this.results,
      totalHits: totalHits ?? this.totalHits,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
      hasSearched: hasSearched ?? this.hasSearched,
    );
  }
}

class SearchController extends Notifier<SearchState> {
  int _searchRequestId = 0;

  @override
  SearchState build() {
    return const SearchState();
  }

  void setQuery(String value) {
    state = state.copyWith(query: value, clearError: true);
  }

  void setScope(BibleSearchScope scope) {
    state = state.copyWith(scope: scope, clearError: true);

    if (state.hasSearched && state.query.trim().isNotEmpty) {
      search();
    }
  }

  void setTranslation(BibleSearchTranslation translation) {
    state = state.copyWith(translation: translation, clearError: true);

    if (state.hasSearched && state.query.trim().isNotEmpty) {
      search();
    }
  }

  Future<void> search() async {
    final query = state.query.trim();
    final requestId = ++_searchRequestId;

    if (query.isEmpty) {
      state = state.copyWith(
        results: const [],
        totalHits: 0,
        isLoading: false,
        hasSearched: false,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(
      results: const [],
      totalHits: 0,
      isLoading: true,
      clearError: true,
      hasSearched: true,
    );

    try {
      final readerState = await ref.read(bibleReaderProvider.future);

      if (requestId != _searchRequestId) {
        return;
      }

      final service = ref.read(bibleSearchServiceProvider);

      final request = BibleSearchQuery(
        query: query,
        scope: state.scope,
        translation: state.translation,
        currentBookId: readerState.selection.bookId,
        limit: 200,
      );
      final results = await service.search(request);
      final totalHits = await service.count(request);

      if (requestId != _searchRequestId) {
        return;
      }

      state = state.copyWith(
        results: results,
        totalHits: totalHits,
        isLoading: false,
        hasSearched: true,
        clearError: true,
      );
      try {
        await ref
            .read(searchHistoryRepositoryProvider)
            .addSearch(
              query: query,
              searchScope: request.scope.name,
              versionFilter: request.translation.name,
              bookId: request.currentBookId,
              resultCount: totalHits,
            );
      } catch (_) {
        // Search results remain available if history cannot be saved.
      }
    } catch (error) {
      if (requestId != _searchRequestId) {
        return;
      }

      state = state.copyWith(
        results: const [],
        isLoading: false,
        error: error.toString(),
        hasSearched: true,
      );
    }
  }

  Future<void> searchValue(String value) async {
    state = state.copyWith(query: value, clearError: true);
    await search();
  }

  void clear() {
    _searchRequestId++;
    state = const SearchState();
  }
}

final searchControllerProvider =
    NotifierProvider<SearchController, SearchState>(SearchController.new);
