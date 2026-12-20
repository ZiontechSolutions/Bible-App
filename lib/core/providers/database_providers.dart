import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/bible_database/bible_database_service.dart';
import '../database/database_initializer.dart';

/// Provides the application's Drift database.
///
/// This database contains user-owned/application data such as:
/// settings, bookmarks, highlights, notes, reading progress,
/// reading plans, and search history.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  return DatabaseInitializer.instance.appDatabase;
});

/// Provides the immutable Bible database service.
///
/// This database contains the bundled Bible content and is kept
/// separate from the application's user-data database.
final bibleDatabaseProvider = Provider<BibleDatabaseService>((ref) {
  return DatabaseInitializer.instance.bibleDatabase;
});
