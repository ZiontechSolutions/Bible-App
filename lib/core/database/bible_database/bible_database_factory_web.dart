import 'package:flutter/services.dart';
import 'package:sqlite3/wasm.dart';
import 'package:typed_data/typed_buffers.dart';

import 'bible_database.dart';

BibleDatabase createBibleDatabasePlatform(String path) {
  return WebBibleDatabase(path);
}

class WebBibleDatabase implements BibleDatabase {
  WebBibleDatabase(this.path);

  final String path;

  CommonDatabase? _database;

  @override
  bool get isOpen => _database != null;

  @override
  Future<void> open() async {
    if (isOpen) {
      return;
    }

    final assetData = await rootBundle.load(path);

    final bytes = assetData.buffer.asUint8List(
      assetData.offsetInBytes,
      assetData.lengthInBytes,
    );

    final fileSystem = InMemoryFileSystem();

    final databaseFile = Uint8Buffer()..addAll(bytes);

    fileSystem.fileData['/bible.db'] = databaseFile;

    final sqlite = await WasmSqlite3.loadFromUrlString('sqlite3.wasm');

    sqlite.registerVirtualFileSystem(fileSystem, makeDefault: true);

    final database = sqlite.open('/bible.db', mode: OpenMode.readOnly);

    _database = database;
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

  CommonDatabase _requireDatabase() {
    final database = _database;

    if (database == null) {
      throw StateError('Web Bible database has not been opened.');
    }

    return database;
  }
}
