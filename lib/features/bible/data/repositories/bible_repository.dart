import '../../domain/models/bible_book.dart';
import '../../domain/models/bible_chapter.dart';
import '../../domain/models/bible_verse.dart';
import '../../domain/models/bible_version.dart';
import '../../../../core/database/bible_database/bible_database_service.dart';

class BibleRepository {
  BibleRepository({
    BibleDatabaseService? databaseService,
    required BibleDatabaseService database,
  }) : _databaseService = databaseService ?? BibleDatabaseService.instance;

  final BibleDatabaseService _databaseService;

  /// Returns all available Bible versions.
  ///
  /// The current database contains:
  /// - KJV
  /// - SWA
  Future<List<BibleVersion>> getVersions() async {
    final rows = await _databaseService.database.query('''
      SELECT
        id,
        code,
        name,
        language,
        is_default
      FROM bible_versions
      ORDER BY id
      ''');

    return rows.map(_mapVersion).toList();
  }

  /// Returns the default Bible version.
  Future<BibleVersion?> getDefaultVersion() async {
    final row = await _databaseService.database.querySingle(
      '''
      SELECT
        id,
        code,
        name,
        language,
        is_default
      FROM bible_versions
      WHERE is_default = ?
      LIMIT 1
      ''',
      [1],
    );

    if (row == null) {
      return null;
    }

    return _mapVersion(row);
  }

  /// Returns all 66 Bible books in canonical order.
  Future<List<BibleBook>> getBooks() async {
    final rows = await _databaseService.database.query('''
      SELECT
        id,
        canonical_number,
        english_name,
        swahili_name,
        testament
      FROM books
      ORDER BY canonical_number
      ''');

    return rows.map(_mapBook).toList();
  }

  /// Returns books belonging to the specified testament.
  ///
  /// [testament] must correspond to the database value:
  /// - OT
  /// - NT
  Future<List<BibleBook>> getBooksByTestament(String testament) async {
    final rows = await _databaseService.database.query(
      '''
      SELECT
        id,
        canonical_number,
        english_name,
        swahili_name,
        testament
      FROM books
      WHERE testament = ?
      ORDER BY canonical_number
      ''',
      [testament],
    );

    return rows.map(_mapBook).toList();
  }

  /// Returns a book by its database ID.
  Future<BibleBook?> getBook(int bookId) async {
    final row = await _databaseService.database.querySingle(
      '''
      SELECT
        id,
        canonical_number,
        english_name,
        swahili_name,
        testament
      FROM books
      WHERE id = ?
      LIMIT 1
      ''',
      [bookId],
    );

    if (row == null) {
      return null;
    }

    return _mapBook(row);
  }

  /// Returns a book by its canonical Bible number.
  ///
  /// Genesis = 1
  /// Revelation = 66
  Future<BibleBook?> getBookByCanonicalNumber(int canonicalNumber) async {
    final row = await _databaseService.database.querySingle(
      '''
      SELECT
        id,
        canonical_number,
        english_name,
        swahili_name,
        testament
      FROM books
      WHERE canonical_number = ?
      LIMIT 1
      ''',
      [canonicalNumber],
    );

    if (row == null) {
      return null;
    }

    return _mapBook(row);
  }

  /// Returns all chapters belonging to a book.
  ///
  /// Chapters are ordered numerically.
  Future<List<BibleChapter>> getChapters(int bookId) async {
    final rows = await _databaseService.database.query(
      '''
      SELECT
        id,
        book_id,
        chapter_number,
        verse_count
      FROM chapters
      WHERE book_id = ?
      ORDER BY chapter_number
      ''',
      [bookId],
    );

    return rows.map(_mapChapter).toList();
  }

  /// Returns a specific chapter.
  Future<BibleChapter?> getChapter(int bookId, int chapterNumber) async {
    final row = await _databaseService.database.querySingle(
      '''
      SELECT
        id,
        book_id,
        chapter_number,
        verse_count
      FROM chapters
      WHERE book_id = ?
        AND chapter_number = ?
      LIMIT 1
      ''',
      [bookId, chapterNumber],
    );

    if (row == null) {
      return null;
    }

    return _mapChapter(row);
  }

  /// Returns all verses for a chapter in one Bible version.
  Future<List<BibleVerse>> getVerses({
    required int versionId,
    required int bookId,
    required int chapterNumber,
  }) async {
    final rows = await _databaseService.database.query(
      '''
      SELECT
        id,
        version_id,
        book_id,
        chapter_id,
        chapter_number,
        verse_number,
        text
      FROM verses
      WHERE version_id = ?
        AND book_id = ?
        AND chapter_number = ?
      ORDER BY verse_number
      ''',
      [versionId, bookId, chapterNumber],
    );

    return rows.map(_mapVerse).toList();
  }

  /// Returns one verse.
  Future<BibleVerse?> getVerse({
    required int versionId,
    required int bookId,
    required int chapterNumber,
    required int verseNumber,
  }) async {
    final row = await _databaseService.database.querySingle(
      '''
      SELECT
        id,
        version_id,
        book_id,
        chapter_id,
        chapter_number,
        verse_number,
        text
      FROM verses
      WHERE version_id = ?
        AND book_id = ?
        AND chapter_number = ?
        AND verse_number = ?
      LIMIT 1
      ''',
      [versionId, bookId, chapterNumber, verseNumber],
    );

    if (row == null) {
      return null;
    }

    return _mapVerse(row);
  }

  /// Returns verses for a chapter from multiple versions.
  ///
  /// This is used by the Parallel Bible reader.
  ///
  /// The returned list contains the verses from all requested versions,
  /// ordered by verse number and then version ID.
  Future<List<BibleVerse>> getParallelVerses({
    required List<int> versionIds,
    required int bookId,
    required int chapterNumber,
  }) async {
    if (versionIds.isEmpty) {
      return const [];
    }

    final placeholders = List.filled(versionIds.length, '?').join(', ');

    final rows = await _databaseService.database.query(
      '''
      SELECT
        id,
        version_id,
        book_id,
        chapter_id,
        chapter_number,
        verse_number,
        text
      FROM verses
      WHERE version_id IN ($placeholders)
        AND book_id = ?
        AND chapter_number = ?
      ORDER BY verse_number, version_id
      ''',
      [...versionIds, bookId, chapterNumber],
    );

    return rows.map(_mapVerse).toList();
  }

  /// Searches the Bible using the database FTS5 index.
  ///
  /// [query] is passed to SQLite FTS5.
  ///
  /// Optional filters:
  /// - [versionId]
  /// - [bookId]
  /// - [testament]
  ///
  /// Testament filtering is performed through the books table.
  ///
  /// FTS5 supports:
  /// - individual words
  /// - multiple words
  /// - phrases using quotes
  /// - FTS5 query syntax
  Future<List<BibleVerse>> search(
    String query, {
    int? versionId,
    int? bookId,
    String? testament,
    int limit = 100,
  }) async {
    final normalizedQuery = query.trim();

    if (normalizedQuery.isEmpty) {
      return const [];
    }

    final parameters = <Object?>[normalizedQuery];

    final conditions = <String>['verses_fts MATCH ?'];

    if (versionId != null) {
      conditions.add('v.version_id = ?');
      parameters.add(versionId);
    }

    if (bookId != null) {
      conditions.add('v.book_id = ?');
      parameters.add(bookId);
    }

    if (testament != null) {
      conditions.add('b.testament = ?');
      parameters.add(testament);
    }

    parameters.add(limit);

    final rows = await _databaseService.database.query('''
      SELECT
        v.id,
        v.version_id,
        v.book_id,
        v.chapter_id,
        v.chapter_number,
        v.verse_number,
        v.text
      FROM verses_fts
      INNER JOIN verses AS v
        ON v.version_id = verses_fts.version_id
        AND v.book_id = verses_fts.book_id
        AND v.chapter_number = verses_fts.chapter_number
        AND v.verse_number = verses_fts.verse_number
      INNER JOIN books AS b
        ON b.id = v.book_id
      WHERE ${conditions.join(' AND ')}
      ORDER BY
        v.book_id,
        v.chapter_number,
        v.verse_number
      LIMIT ?
      ''', parameters);

    return rows.map(_mapVerse).toList();
  }

  BibleVersion _mapVersion(Map<String, Object?> row) {
    return BibleVersion(
      id: _asInt(row['id']),
      code: _asString(row['code']),
      name: _asString(row['name']),
      language: _asString(row['language']),
      isDefault: _asBool(row['is_default']),
    );
  }

  BibleBook _mapBook(Map<String, Object?> row) {
    return BibleBook(
      id: _asInt(row['id']),
      canonicalNumber: _asInt(row['canonical_number']),
      englishName: _asString(row['english_name']),
      swahiliName: _asString(row['swahili_name']),
      testament: _asString(row['testament']),
    );
  }

  BibleChapter _mapChapter(Map<String, Object?> row) {
    return BibleChapter(
      id: _asInt(row['id']),
      bookId: _asInt(row['book_id']),
      chapterNumber: _asInt(row['chapter_number']),
      verseCount: _asInt(row['verse_count']),
    );
  }

  BibleVerse _mapVerse(Map<String, Object?> row) {
    return BibleVerse(
      id: _asInt(row['id']),
      versionId: _asInt(row['version_id']),
      bookId: _asInt(row['book_id']),
      chapterId: _asInt(row['chapter_id']),
      chapterNumber: _asInt(row['chapter_number']),
      verseNumber: _asInt(row['verse_number']),
      text: _asString(row['text']),
    );
  }

  int _asInt(Object? value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    throw StateError('Expected integer database value, got: $value');
  }

  String _asString(Object? value) {
    if (value is String) {
      return value;
    }

    throw StateError('Expected string database value, got: $value');
  }

  bool _asBool(Object? value) {
    if (value is bool) {
      return value;
    }

    if (value is num) {
      return value != 0;
    }

    throw StateError('Expected boolean database value, got: $value');
  }
}
