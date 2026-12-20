import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'bible_database.dart';

BibleDatabase createBibleDatabasePlatform(String path) {
  return NativeBibleDatabase(path);
}

class NativeBibleDatabase implements BibleDatabase {
  NativeBibleDatabase(this.path);

  final String path;

  sqlite.Database? _database;

  @override
  bool get isOpen => _database != null;

  @override
  Future<void> open() async {
    if (_database != null) {
      return;
    }

    _database = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
  }

  @override
  Future<void> close() async {
    _database?.close();
    _database = null;
  }

  @override
  Future<List<Map<String, Object?>>> query(
    String sql, [
    List<Object?> parameters = const [],
  ]) async {
    final database = _requireDatabase();

    final result = database.select(sql, parameters);

    return result.map((row) => Map<String, Object?>.from(row)).toList();
  }

  @override
  Future<Map<String, Object?>?> querySingle(
    String sql, [
    List<Object?> parameters = const [],
  ]) async {
    final rows = await query(sql, parameters);

    if (rows.isEmpty) {
      return null;
    }

    return rows.first;
  }

  sqlite.Database _requireDatabase() {
    final database = _database;

    if (database == null) {
      throw StateError('Bible database is not open.');
    }

    return database;
  }
}
