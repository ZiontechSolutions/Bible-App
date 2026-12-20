import 'bible_database.dart';
import 'bible_database_factory.dart';
import 'bible_database_installer.dart';

class BibleDatabaseService {
  BibleDatabaseService._();

  static final BibleDatabaseService instance = BibleDatabaseService._();

  BibleDatabase? _database;

  String? _databasePath;

  bool get isInitialized => _database != null;

  BibleDatabase get database {
    final database = _database;

    if (database == null) {
      throw StateError('Bible database has not been initialized.');
    }

    return database;
  }

  String get databasePath {
    final path = _databasePath;

    if (path == null) {
      throw StateError('Bible database has not been initialized.');
    }

    return path;
  }

  Future<void> initialize() async {
    if (_database != null) {
      return;
    }

    final path = await BibleDatabaseInstaller.install();

    final database = createBibleDatabase(path);

    await database.open();

    _database = database;
    _databasePath = path;
  }

  Future<void> close() async {
    await _database?.close();

    _database = null;
    _databasePath = null;
  }
}
