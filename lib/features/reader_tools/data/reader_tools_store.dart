import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';

/// Personal reader data lives in the same database as the user's studies.
class ReaderToolsStore {
  ReaderToolsStore(this.db);
  final AppDatabase db;

  static const tables = [
    'settings',
    'bookmarks',
    'favorites',
    'highlights',
    'verse_comments',
    'chapter_comments',
    'notes',
    'reading_progress',
    'reading_plans',
    'reading_plan_items',
    'search_history',
    'study_workspaces',
    'study_workspace_verses',
    'study_workspace_observations',
    'study_workspace_research_excerpts',
    'reader_history',
    'verse_links',
    'study_collections',
  ];

  Future<void> visit(int version, int book, int chapter, int verse) async {
    await db.transaction(() async {
      await db.customStatement(
        'INSERT OR REPLACE INTO reader_history '
        '(version_id, book_id, chapter, verse, visited_at) VALUES (?, ?, ?, ?, ?)',
        [version, book, chapter, verse, DateTime.now().millisecondsSinceEpoch],
      );
      await db.customStatement(
        'DELETE FROM reader_history WHERE rowid NOT IN '
        '(SELECT rowid FROM reader_history ORDER BY visited_at DESC LIMIT 500)',
      );
    });
  }

  Future<List<Map<String, Object?>>> history() =>
      _rows('SELECT * FROM reader_history ORDER BY visited_at DESC');

  Future<List<Map<String, Object?>>> _rows(
    String sql, [
    List<Variable> vars = const [],
  ]) async => (await db.customSelect(sql, variables: vars).get())
      .map((r) => r.data)
      .toList();

  Future<void> link(
    int book,
    int chapter,
    int verse,
    int targetBook,
    int targetChapter,
    int targetVerse,
    String label,
  ) async {
    await db.transaction(() async {
      for (final a in [
        (book, chapter, verse, targetBook, targetChapter, targetVerse),
        (targetBook, targetChapter, targetVerse, book, chapter, verse),
      ]) {
        await db.customStatement(
          'INSERT OR REPLACE INTO verse_links '
          '(book_id, chapter, verse, target_book, target_chapter, target_verse, label) '
          'VALUES (?, ?, ?, ?, ?, ?, ?)',
          [a.$1, a.$2, a.$3, a.$4, a.$5, a.$6, label],
        );
      }
    });
  }

  Future<List<Map<String, Object?>>> links(
    int book,
    int chapter,
    int verse,
  ) => _rows(
    'SELECT * FROM verse_links WHERE book_id = ? AND chapter = ? AND verse = ?',
    [
      Variable.withInt(book),
      Variable.withInt(chapter),
      Variable.withInt(verse),
    ],
  );

  Future<void> removeLink(
    int book,
    int chapter,
    int verse,
    int b,
    int c,
    int v,
  ) => db.transaction(() async {
    for (final a in [
      (book, chapter, verse, b, c, v),
      (b, c, v, book, chapter, verse),
    ]) {
      await db.customStatement(
        'DELETE FROM verse_links WHERE book_id = ? AND chapter = ? '
        'AND verse = ? AND target_book = ? AND target_chapter = ? AND target_verse = ?',
        [a.$1, a.$2, a.$3, a.$4, a.$5, a.$6],
      );
    }
  });

  Future<void> setCollection(int study, String name) => db.customStatement(
    'INSERT OR REPLACE INTO study_collections (study_id, name) VALUES (?, ?)',
    [study, name.trim()],
  );

  Future<Map<int, String>> collections() async => {
    for (final row in await _rows('SELECT * FROM study_collections'))
      row['study_id'] as int: row['name'] as String,
  };

  Future<String> exportJson() async {
    return db.transaction(() async {
      final data = <String, Object?>{};
      for (final table in tables) {
        data[table] = await _rows('SELECT * FROM "$table"');
      }
      return jsonEncode({
        'format': 'bible-study-backup',
        'version': 1,
        'tables': data,
      });
    });
  }

  /// Validate the complete file before replacing any local data.
  Future<void> restoreJson(String source) async {
    final root = jsonDecode(source);
    if (root is! Map ||
        root['format'] != 'bible-study-backup' ||
        root['version'] != 1 ||
        root['tables'] is! Map) {
      throw const FormatException('Unrecognized Bible Study backup.');
    }
    final data = root['tables'] as Map;
    final validated = <String, List<Map<String, Object?>>>{};
    for (final table in tables) {
      final columns = (await _rows('PRAGMA table_info("$table")'))
          .map((r) => r['name'] as String)
          .toSet();
      final rows = data[table];
      if (rows is! List) throw FormatException('Missing table: $table');
      final checked = <Map<String, Object?>>[];
      for (final row in rows) {
        if (row is! Map ||
            row.keys.any((k) => k is! String || !columns.contains(k)) ||
            row.values.any(
              (v) => v != null && v is! String && v is! num && v is! bool,
            )) {
          throw FormatException('Invalid data in $table');
        }
        checked.add(Map<String, Object?>.from(row));
      }
      validated[table] = checked;
    }
    await db.transaction(() async {
      for (final table in tables) {
        await db.customStatement('DELETE FROM "$table"');
        for (final row in validated[table]!) {
          if (row.isEmpty) throw FormatException('Empty row in $table');
          final columns = row.keys.map((k) => '"$k"').join(', ');
          final marks = List.filled(row.length, '?').join(', ');
          await db.customStatement(
            'INSERT INTO "$table" ($columns) VALUES ($marks)',
            row.values.map((v) => v is bool ? (v ? 1 : 0) : v).toList(),
          );
        }
      }
    });
    db.notifyUpdates({for (final table in tables) TableUpdate(table)});
  }
}
