import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/bible/data/repositories/bible_repository.dart';
import '../../features/notes/data/repositories/notes_repository.dart';
import '../../features/reading_plans/data/repositories/reading_repository.dart';
import '../../features/saved/data/repositories/saved_repository.dart';
import '../../features/search/data/repositories/search_history_repository.dart';
import '../../features/settings/data/repositories/settings_repository.dart';

import 'database_providers.dart';

/// Provides the Bible content repository.
///
/// The repository reads from the immutable bundled Bible database.
final bibleRepositoryProvider = Provider<BibleRepository>((ref) {
  final bibleDatabase = ref.watch(bibleDatabaseProvider);

  return BibleRepository(database: bibleDatabase);
});

/// Provides the application settings repository.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return SettingsRepository(database.settingsDao);
});

/// Provides the saved-content repository.
///
/// Handles:
/// - Bookmarks
/// - Favorites
/// - Highlights
final savedRepositoryProvider = Provider<SavedRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return SavedRepository(
    bookmarkDao: database.bookmarkDao,
    highlightDao: database.highlightDao,
  );
});

/// Provides the notes repository.
///
/// Handles:
/// - Verse comments
/// - Chapter comments
/// - General notes
final notesRepositoryProvider = Provider<NotesRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return NotesRepository(database.notesDao);
});

/// Provides the reading repository.
///
/// Handles:
/// - Reading progress
/// - Reading plans
/// - Reading plan items
final readingRepositoryProvider = Provider<ReadingRepository>((ref) {
  final database = ref.watch(appDatabaseProvider);

  return ReadingRepository(database.readingDao);
});

/// Provides the search-history repository.
final searchHistoryRepositoryProvider = Provider<SearchHistoryRepository>((
  ref,
) {
  final database = ref.watch(appDatabaseProvider);

  return SearchHistoryRepository(database.searchDao);
});
