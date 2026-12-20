import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'dao/bookmark_dao.dart';
import 'dao/highlight_dao.dart';
import 'dao/notes_dao.dart';
import 'dao/reading_dao.dart';
import 'dao/search_dao.dart';
import 'dao/settings_dao.dart';
import 'dao/study_workspace_dao.dart';

import 'tables/bookmark_tables.dart';
import 'tables/highlight_tables.dart';
import 'tables/notes_tables.dart';
import 'tables/reading_tables.dart';
import 'tables/search_tables.dart';
import 'tables/settings_tables.dart';
import 'tables/study_workspace_tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    // Existing application tables.
    Settings,
    Bookmarks,
    Favorites,
    Highlights,
    VerseComments,
    ChapterComments,
    Notes,
    ReadingProgress,
    ReadingPlans,
    ReadingPlanItems,
    SearchHistory,

    // Bible study workspace tables.
    StudyWorkspaces,
    StudyWorkspaceVerses,
    StudyWorkspaceObservations,
    StudyWorkspaceResearchExcerpts,
  ],
  daos: [
    // Existing application DAOs.
    SettingsDao,
    BookmarkDao,
    HighlightDao,
    NotesDao,
    ReadingDao,
    SearchDao,

    // Bible study workspace DAO.
    StudyWorkspaceDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'bible_app',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement(
        'CREATE TABLE IF NOT EXISTS reader_history ('
        'version_id INTEGER NOT NULL, book_id INTEGER NOT NULL, '
        'chapter INTEGER NOT NULL, verse INTEGER NOT NULL, visited_at INTEGER NOT NULL, '
        'PRIMARY KEY (version_id, book_id, chapter, verse))',
      );
      await customStatement(
        'CREATE TABLE IF NOT EXISTS verse_links ('
        'book_id INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL, '
        'target_book INTEGER NOT NULL, target_chapter INTEGER NOT NULL, '
        'target_verse INTEGER NOT NULL, label TEXT NOT NULL, '
        'PRIMARY KEY (book_id, chapter, verse, target_book, target_chapter, target_verse))',
      );
      await customStatement(
        'CREATE TABLE IF NOT EXISTS study_collections ('
        'study_id INTEGER PRIMARY KEY, name TEXT NOT NULL)',
      );
    },
    onCreate: (Migrator migrator) async {
      await migrator.createAll();
    },
    onUpgrade: (Migrator migrator, int from, int to) async {
      if (from < 2) {
        await migrator.createTable(studyWorkspaces);
        await migrator.createTable(studyWorkspaceVerses);
        await migrator.createTable(studyWorkspaceObservations);
        await migrator.createTable(studyWorkspaceResearchExcerpts);
      }
    },
  );
}
