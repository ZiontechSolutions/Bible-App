import 'package:bible_app/core/database/bible_database/bible_database_service.dart';

import '../../domain/models/bible_search_query.dart';
import '../../domain/models/bible_search_result.dart';
import '../../domain/services/search_reference_parser.dart';

class BibleSearchService {
  BibleSearchService({
    BibleDatabaseService? databaseService,
    SearchReferenceParser? referenceParser,
  }) : _databaseService = databaseService ?? BibleDatabaseService.instance,
       _referenceParser = referenceParser ?? SearchReferenceParser();

  final BibleDatabaseService _databaseService;
  final SearchReferenceParser _referenceParser;

  Future<int> count(BibleSearchQuery request) async {
    final value = request.query.trim();
    if (value.isEmpty) return 0;
    final reference = await _parseReference(value);
    final bookOnly = reference == null ? await _parseBookOnly(value) : null;
    final isText = reference == null && bookOnly == null;
    final fts = isText ? _buildFtsQuery(request) : '';
    if (isText && fts.isEmpty) return 0;
    final parameters = <Object?>[];
    final version = _versionCondition(
      request.translation,
      parameters,
      tableAlias: isText ? 'f' : 'v',
    );
    final scope = _scopeCondition(
      request.scope,
      request.currentBookId,
      parameters,
      tableAlias: isText ? 'f' : 'v',
    );
    var where = '';
    if (reference != null) {
      parameters.insertAll(0, [reference.bookName, reference.chapter]);
      where = 'LOWER(b.english_name) = LOWER(?) AND v.chapter_number = ?';
      if (reference.verse != null) {
        where += ' AND v.verse_number = ?';
        parameters.insert(2, reference.verse);
      }
    } else if (bookOnly != null) {
      parameters.insert(0, bookOnly);
      where = 'LOWER(b.english_name) = LOWER(?)';
    } else {
      parameters.insert(0, fts);
      where = 'verses_fts MATCH ?';
    }
    final table = isText ? 'verses_fts f' : 'verses v';
    final countAlias = isText ? 'f' : 'v';
    final rows = await _databaseService.database.query(
      'SELECT COUNT(*) AS total FROM $table INNER JOIN bible_versions bv ON bv.id = $countAlias.version_id INNER JOIN books b ON b.id = $countAlias.book_id WHERE $where $version $scope',
      parameters,
    );
    final total = rows.isEmpty ? null : rows.first['total'];
    return total is int ? total : int.tryParse('$total') ?? 0;
  }

  Future<List<BibleSearchResult>> search(BibleSearchQuery request) async {
    final query = request.query.trim();

    if (query.isEmpty) {
      return const [];
    }

    final reference = await _parseReference(query);

    if (reference != null) {
      return _searchReference(request, reference);
    }

    final bookOnly = await _parseBookOnly(query);

    if (bookOnly != null) {
      return _searchBook(request, bookOnly);
    }

    return _searchText(request);
  }

  Future<List<BibleSearchResult>> _searchReference(
    BibleSearchQuery request,
    BibleReference reference,
  ) async {
    final parameters = <Object?>[reference.bookName, reference.chapter];

    final versionCondition = _versionCondition(request.translation, parameters);

    final scopeCondition = _scopeCondition(
      request.scope,
      request.currentBookId,
      parameters,
      tableAlias: 'v',
    );

    final verseCondition = reference.verse == null
        ? ''
        : ' AND v.verse_number = ?';

    if (reference.verse != null) {
      parameters.add(reference.verse);
    }

    final sql =
        '''
SELECT
  v.version_id,
  bv.code AS version_code,
  bv.name AS version_name,
  v.book_id,
  b.english_name AS book_name,
  b.swahili_name AS swahili_book_name,
  b.testament,
  v.chapter_number,
  v.verse_number,
  v.text
FROM verses v
INNER JOIN bible_versions bv
  ON bv.id = v.version_id
INNER JOIN books b
  ON b.id = v.book_id
WHERE LOWER(b.english_name) = LOWER(?)
  AND v.chapter_number = ?
  $verseCondition
  $versionCondition
  $scopeCondition
ORDER BY v.version_id, v.verse_number
LIMIT ${_safeLimit(request.limit)}
''';

    final rows = await _databaseService.database.query(sql, parameters);

    return rows.map(_mapResult).toList();
  }

  Future<List<BibleSearchResult>> _searchBook(
    BibleSearchQuery request,
    String bookName,
  ) async {
    final parameters = <Object?>[bookName];

    final versionCondition = _versionCondition(request.translation, parameters);

    final scopeCondition = _scopeCondition(
      request.scope,
      request.currentBookId,
      parameters,
      tableAlias: 'v',
    );

    final sql =
        '''
SELECT
  v.version_id,
  bv.code AS version_code,
  bv.name AS version_name,
  v.book_id,
  b.english_name AS book_name,
  b.swahili_name AS swahili_book_name,
  b.testament,
  v.chapter_number,
  v.verse_number,
  v.text
FROM verses v
INNER JOIN bible_versions bv
  ON bv.id = v.version_id
INNER JOIN books b
  ON b.id = v.book_id
WHERE LOWER(b.english_name) = LOWER(?)
  $versionCondition
  $scopeCondition
ORDER BY b.canonical_number, v.chapter_number, v.verse_number, v.version_id
LIMIT ${_safeLimit(request.limit)}
''';

    final rows = await _databaseService.database.query(sql, parameters);

    return rows.map(_mapResult).toList();
  }

  Future<List<BibleSearchResult>> _searchText(BibleSearchQuery request) async {
    final ftsQuery = _buildFtsQuery(request);

    if (ftsQuery.isEmpty) {
      return const [];
    }

    final parameters = <Object?>[ftsQuery];

    final versionCondition = _versionCondition(
      request.translation,
      parameters,
      tableAlias: 'f',
    );

    final scopeCondition = _scopeCondition(
      request.scope,
      request.currentBookId,
      parameters,
      tableAlias: 'f',
    );

    final sql =
        '''
SELECT
  f.version_id,
  bv.code AS version_code,
  bv.name AS version_name,
  f.book_id,
  b.english_name AS book_name,
  b.swahili_name AS swahili_book_name,
  b.testament,
  f.chapter_number,
  f.verse_number,
  f.text
FROM verses_fts f
INNER JOIN bible_versions bv
  ON bv.id = f.version_id
INNER JOIN books b
  ON b.id = f.book_id
WHERE verses_fts MATCH ?
  $versionCondition
  $scopeCondition
ORDER BY b.canonical_number, f.chapter_number, f.verse_number, f.version_id
LIMIT ${_safeLimit(request.limit)}
''';

    final rows = await _databaseService.database.query(sql, parameters);

    return rows.map(_mapResult).toList();
  }

  String _buildFtsQuery(BibleSearchQuery request) {
    final value = request.query.trim();

    if (value.isEmpty) {
      return '';
    }

    if (request.searchType == BibleSearchType.phrase ||
        _looksLikePhrase(value)) {
      final phrase = _escapeFtsPhrase(value);

      return phrase.isEmpty ? '' : '"$phrase"';
    }

    final words = value
        .split(RegExp(r'\s+'))
        .map(_escapeFtsToken)
        .where((word) => word.isNotEmpty)
        .toList();

    if (words.isEmpty) {
      return '';
    }

    return words.join(' AND ');
  }

  Future<BibleReference?> _parseReference(String input) async {
    final known = _referenceParser.parse(input);
    if (known != null) return known;
    final match = RegExp(r'^(.+?)\s+(\d+)(?::(\d+))?$')
        .firstMatch(input.trim().replaceAll(RegExp(r'\s+'), ' '));
    if (match == null) return null;
    final bookInput = match.group(1)!.trim();
    final chapter = int.tryParse(match.group(2)!);
    final verseText = match.group(3);
    final verse = verseText == null ? null : int.tryParse(verseText);
    if (chapter == null ||
        chapter < 1 ||
        (verseText != null && (verse == null || verse < 1))) {
      return null;
    }
    final rows = await _databaseService.database.query(
      'SELECT english_name FROM books WHERE LOWER(english_name) = LOWER(?) OR LOWER(swahili_name) = LOWER(?) LIMIT 1',
      [bookInput, bookInput],
    );
    if (rows.isEmpty) return null;
    return BibleReference(
      bookName: rows.first['english_name']?.toString() ?? bookInput,
      chapter: chapter,
      verse: verse,
    );
  }

  Future<String?> _parseBookOnly(String input) async {
    final known = _referenceParser.parseBookOnly(input);
    if (known != null) return known;
    final rows = await _databaseService.database.query(
      'SELECT english_name FROM books WHERE LOWER(english_name) = LOWER(?) OR LOWER(swahili_name) = LOWER(?) LIMIT 1',
      [input.trim(), input.trim()],
    );
    return rows.isEmpty ? null : rows.first['english_name']?.toString();
  }

  bool _looksLikePhrase(String value) {
    return value.length >= 2 && value.startsWith('"') && value.endsWith('"');
  }

  String _escapeFtsPhrase(String value) {
    return value
        .replaceFirst(RegExp(r'^"+'), '')
        .replaceFirst(RegExp(r'"+$'), '')
        .replaceAll('"', ' ')
        .trim();
  }

  String _escapeFtsToken(String value) {
    return value.replaceAll('"', '').replaceAll("'", '').trim();
  }

  String _versionCondition(
    BibleSearchTranslation translation,
    List<Object?> parameters, {
    String tableAlias = 'v',
  }) {
    switch (translation) {
      case BibleSearchTranslation.kjv:
        parameters.add('KJV');
        return ' AND $tableAlias.version_id IN '
            '(SELECT id FROM bible_versions WHERE UPPER(code) = UPPER(?))';

      case BibleSearchTranslation.swahili:
        parameters.add('SWA');
        return ' AND $tableAlias.version_id IN '
            '(SELECT id FROM bible_versions WHERE UPPER(code) = UPPER(?))';

      case BibleSearchTranslation.both:
        return '';
    }
  }

  String _scopeCondition(
    BibleSearchScope scope,
    int? currentBookId,
    List<Object?> parameters, {
    required String tableAlias,
  }) {
    switch (scope) {
      case BibleSearchScope.wholeBible:
        return '';

      case BibleSearchScope.oldTestament:
        parameters.add('OT');
        return ' AND b.testament = ?';

      case BibleSearchScope.newTestament:
        parameters.add('NT');
        return ' AND b.testament = ?';

      case BibleSearchScope.currentBook:
        if (currentBookId == null) {
          // Do not silently search the entire Bible when the current book
          // is unavailable.
          return ' AND 1 = 0';
        }

        parameters.add(currentBookId);
        return ' AND $tableAlias.book_id = ?';
    }
  }

  int _safeLimit(int limit) {
    if (limit < 1) {
      return 1;
    }

    if (limit > 500) {
      return 500;
    }

    return limit;
  }

  BibleSearchResult _mapResult(Map<String, Object?> row) {
    return BibleSearchResult(
      versionId: _asInt(row['version_id']),
      versionCode: row['version_code']?.toString() ?? '',
      versionName: row['version_name']?.toString() ?? '',
      bookId: _asInt(row['book_id']),
      bookName: row['book_name']?.toString() ?? '',
      swahiliBookName: row['swahili_book_name']?.toString() ?? '',
      testament: row['testament']?.toString() ?? '',
      chapterNumber: _asInt(row['chapter_number']),
      verseNumber: _asInt(row['verse_number']),
      text: row['text']?.toString() ?? '',
    );
  }

  int _asInt(Object? value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
