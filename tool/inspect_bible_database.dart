// ignore_for_file: avoid_print

import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

void main() {
  final file = File('assets/database/bible.db');

  if (!file.existsSync()) {
    stderr.writeln('ERROR: Bible database not found at ${file.path}');
    exitCode = 1;
    return;
  }

  final database = sqlite3.open(file.path, mode: OpenMode.readOnly);

  try {
    print('');
    print('============================================================');
    print('BIBLE DATABASE SCHEMA INSPECTION');
    print('============================================================');
    print('Database: ${file.absolute.path}');
    print('');

    _printDatabaseInfo(database);
    _printTables(database);
    _printTableSchemas(database);
    _printIndexes(database);
    _printCounts(database);
    _printSampleRows(database);
    _printFtsTables(database);

    print('');
    print('============================================================');
    print('INSPECTION COMPLETE');
    print('============================================================');
  } finally {
    database.close();
  }
}

void _printDatabaseInfo(Database database) {
  print('------------------------------------------------------------');
  print('DATABASE INFORMATION');
  print('------------------------------------------------------------');

  final sqliteVersion = database.select('SELECT sqlite_version() AS version');

  print('SQLite version: ${sqliteVersion.first['version']}');
  print('');
}

void _printTables(Database database) {
  print('------------------------------------------------------------');
  print('TABLES');
  print('------------------------------------------------------------');

  final rows = database.select('''
    SELECT
      name,
      type
    FROM sqlite_master
    WHERE type IN ('table', 'view')
    ORDER BY type, name
  ''');

  for (final row in rows) {
    print('${row['type']}: ${row['name']}');
  }

  print('');
}

void _printTableSchemas(Database database) {
  print('------------------------------------------------------------');
  print('TABLE SCHEMAS');
  print('------------------------------------------------------------');

  final tables = database.select('''
    SELECT name
    FROM sqlite_master
    WHERE type = 'table'
      AND name NOT LIKE 'sqlite_%'
    ORDER BY name
  ''');

  for (final table in tables) {
    final tableName = table['name'] as String;

    print('');
    print('TABLE: $tableName');
    print('............................................................');

    final columns = database.select('PRAGMA table_info("$tableName")');

    for (final column in columns) {
      print(
        '  ${column['name']} '
        '| type=${column['type']} '
        '| notnull=${column['notnull']} '
        '| default=${column['dflt_value']} '
        '| pk=${column['pk']}',
      );
    }
  }

  print('');
}

void _printIndexes(Database database) {
  print('------------------------------------------------------------');
  print('INDEXES');
  print('------------------------------------------------------------');

  final rows = database.select('''
    SELECT
      name,
      tbl_name,
      sql
    FROM sqlite_master
    WHERE type = 'index'
      AND name NOT LIKE 'sqlite_%'
    ORDER BY tbl_name, name
  ''');

  if (rows.isEmpty) {
    print('No user-defined indexes found.');
  }

  for (final row in rows) {
    print('');
    print('INDEX: ${row['name']}');
    print('TABLE: ${row['tbl_name']}');
    print('SQL: ${row['sql']}');
  }

  print('');
}

void _printCounts(Database database) {
  print('------------------------------------------------------------');
  print('ROW COUNTS');
  print('------------------------------------------------------------');

  final tables = database.select('''
    SELECT name
    FROM sqlite_master
    WHERE type = 'table'
      AND name NOT LIKE 'sqlite_%'
      AND name NOT LIKE '%_content'
      AND name NOT LIKE '%_data'
      AND name NOT LIKE '%_idx'
      AND name NOT LIKE '%_docsize'
      AND name NOT LIKE '%_config'
    ORDER BY name
  ''');

  for (final table in tables) {
    final tableName = table['name'] as String;

    try {
      final result = database.select(
        'SELECT COUNT(*) AS count FROM "$tableName"',
      );

      print('$tableName: ${result.first['count']} rows');
    } catch (_) {
      print('$tableName: unable to count');
    }
  }

  print('');
}

void _printSampleRows(Database database) {
  print('------------------------------------------------------------');
  print('SAMPLE DATA');
  print('------------------------------------------------------------');

  final tables = database.select('''
    SELECT name
    FROM sqlite_master
    WHERE type = 'table'
      AND name NOT LIKE 'sqlite_%'
    ORDER BY name
  ''');

  for (final table in tables) {
    final tableName = table['name'] as String;

    try {
      final rows = database.select('SELECT * FROM "$tableName" LIMIT 3');

      if (rows.isEmpty) {
        continue;
      }

      print('');
      print('TABLE: $tableName');
      print('............................................................');

      for (final row in rows) {
        print(Map<String, Object?>.from(row));
      }
    } catch (_) {
      // Some SQLite internal/FTS tables cannot be queried normally.
    }
  }

  print('');
}

void _printFtsTables(Database database) {
  print('------------------------------------------------------------');
  print('FTS5 / SEARCH TABLES');
  print('------------------------------------------------------------');

  final rows = database.select('''
    SELECT
      name,
      sql
    FROM sqlite_master
    WHERE type = 'table'
      AND (
        sql LIKE '%fts5%'
        OR name LIKE '%fts%'
        OR name LIKE '%search%'
      )
    ORDER BY name
  ''');

  if (rows.isEmpty) {
    print('No obvious FTS5/search tables found.');
  }

  for (final row in rows) {
    print('');
    print('TABLE: ${row['name']}');
    print('SQL: ${row['sql']}');
  }

  print('');
}
