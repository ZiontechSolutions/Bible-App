import 'app_database.dart';
import 'bible_database/bible_database_service.dart';

class DatabaseInitializer {
  DatabaseInitializer._();

  static final DatabaseInitializer instance = DatabaseInitializer._();

  AppDatabase? _appDatabase;

  AppDatabase get appDatabase {
    final database = _appDatabase;

    if (database == null) {
      throw StateError('Application database has not been initialized.');
    }

    return database;
  }

  BibleDatabaseService get bibleDatabase => BibleDatabaseService.instance;

  Future<void> initialize() async {
    _appDatabase ??= AppDatabase();

    if (!BibleDatabaseService.instance.isInitialized) {
      await BibleDatabaseService.instance.initialize();
    }
  }

  Future<void> close() async {
    await BibleDatabaseService.instance.close();

    await _appDatabase?.close();

    _appDatabase = null;
  }
}
