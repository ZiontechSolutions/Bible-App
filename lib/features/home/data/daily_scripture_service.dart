import '../../../../core/database/bible_database/bible_database.dart';

class DailyScripture {
  const DailyScripture({
    required this.theme,
    required this.bookId,
    required this.bookName,
    required this.chapterNumber,
    required this.startVerseNumber,
    required this.endVerseNumber,
    required this.kjvVersionId,
    required this.kjvText,
    this.swahiliText,
  });

  final String theme;
  final int bookId;
  final String bookName;
  final int chapterNumber;
  final int startVerseNumber;
  final int endVerseNumber;
  final int kjvVersionId;
  final String kjvText;
  final String? swahiliText;

  String get reference => endVerseNumber == startVerseNumber
      ? '$bookName $chapterNumber:$startVerseNumber'
      : '$bookName $chapterNumber:$startVerseNumber-$endVerseNumber';
}

/// Selects a short, curated passage for the day's theme.
///
/// Themes follow the weekday; passages rotate weekly within each theme. This
/// keeps the daily reading intentional and stable across translations instead
/// of advancing through Bible rows in database order.
class DailyScriptureService {
  const DailyScriptureService(this._database);

  final BibleDatabase _database;

  Future<DailyScripture?> forDate(DateTime date) async {
    final versions = await _database.query(
      '''
      SELECT id, code
      FROM bible_versions
      WHERE code IN (?, ?)
      ''',
      const ['KJV', 'SWA'],
    );

    final versionIds = <String, int>{
      for (final version in versions)
        version['code'] as String: version['id'] as int,
    };
    final kjvVersionId = versionIds['KJV'];
    if (kjvVersionId == null) return null;

    final theme = _themes[date.weekday - 1];
    final weekIndex = date.difference(DateTime(date.year)).inDays ~/ 7;

    // Continue to the next curated passage if a particular Bible database
    // does not contain one of the named books or verses.
    for (var offset = 0; offset < theme.passages.length; offset++) {
      final passage =
          theme.passages[(weekIndex + offset) % theme.passages.length];
      final kjvRows = await _database.query(
        '''
        SELECT b.id AS book_id, b.english_name AS book_name,
               v.chapter_number, v.verse_number, v.text
        FROM verses v
        INNER JOIN books b ON b.id = v.book_id
        WHERE v.version_id = ?
          AND b.english_name = ?
          AND v.chapter_number = ?
          AND v.verse_number BETWEEN ? AND ?
        ORDER BY v.verse_number
        ''',
        [
          kjvVersionId,
          passage.book,
          passage.chapter,
          passage.startVerse,
          passage.endVerse,
        ],
      );

      if (kjvRows.isEmpty) continue;

      final bookId = kjvRows.first['book_id'] as int;
      final actualStart = kjvRows.first['verse_number'] as int;
      final actualEnd = kjvRows.last['verse_number'] as int;
      final swahiliVersionId = versionIds['SWA'];
      final swahiliRows = swahiliVersionId == null
          ? <Map<String, Object?>>[]
          : await _database.query(
              '''
              SELECT text
              FROM verses
              WHERE version_id = ?
                AND book_id = ?
                AND chapter_number = ?
                AND verse_number BETWEEN ? AND ?
              ORDER BY verse_number
              ''',
              [
                swahiliVersionId,
                bookId,
                passage.chapter,
                actualStart,
                actualEnd,
              ],
            );

      return DailyScripture(
        theme: theme.name,
        bookId: bookId,
        bookName: kjvRows.first['book_name'] as String,
        chapterNumber: passage.chapter,
        startVerseNumber: actualStart,
        endVerseNumber: actualEnd,
        kjvVersionId: kjvVersionId,
        kjvText: _joinVerses(kjvRows),
        swahiliText: swahiliRows.isEmpty ? null : _joinVerses(swahiliRows),
      );
    }

    return null;
  }

  String _joinVerses(List<Map<String, Object?>> rows) {
    return rows.map((row) => row['text'] as String).join(' ');
  }
}

class _DailyTheme {
  const _DailyTheme(this.name, this.passages);

  final String name;
  final List<({String book, int chapter, int startVerse, int endVerse})>
  passages;
}

const _themes = <_DailyTheme>[
  _DailyTheme('Hope', [
    (book: 'Psalms', chapter: 42, startVerse: 8, endVerse: 11),
    (book: 'Romans', chapter: 15, startVerse: 12, endVerse: 13),
    (book: 'Isaiah', chapter: 40, startVerse: 28, endVerse: 31),
    (book: 'Lamentations', chapter: 3, startVerse: 21, endVerse: 24),
    (book: '1 Peter', chapter: 1, startVerse: 3, endVerse: 5),
  ]),
  _DailyTheme('Faith', [
    (book: 'Hebrews', chapter: 11, startVerse: 1, endVerse: 6),
    (book: 'Proverbs', chapter: 3, startVerse: 5, endVerse: 8),
    (book: 'Mark', chapter: 11, startVerse: 22, endVerse: 24),
    (book: '2 Corinthians', chapter: 5, startVerse: 6, endVerse: 9),
    (book: 'Romans', chapter: 10, startVerse: 14, endVerse: 17),
  ]),
  _DailyTheme('Wisdom', [
    (book: 'James', chapter: 1, startVerse: 2, endVerse: 8),
    (book: 'Proverbs', chapter: 2, startVerse: 1, endVerse: 6),
    (book: 'Psalms', chapter: 119, startVerse: 97, endVerse: 105),
    (book: 'Proverbs', chapter: 9, startVerse: 8, endVerse: 12),
    (book: 'Colossians', chapter: 3, startVerse: 12, endVerse: 17),
  ]),
  _DailyTheme('Love', [
    (book: '1 Corinthians', chapter: 13, startVerse: 4, endVerse: 8),
    (book: 'John', chapter: 15, startVerse: 9, endVerse: 13),
    (book: '1 John', chapter: 4, startVerse: 7, endVerse: 12),
    (book: 'Romans', chapter: 12, startVerse: 9, endVerse: 13),
    (book: 'Ephesians', chapter: 4, startVerse: 1, endVerse: 6),
  ]),
  _DailyTheme('Peace', [
    (book: 'Philippians', chapter: 4, startVerse: 4, endVerse: 9),
    (book: 'John', chapter: 14, startVerse: 25, endVerse: 27),
    (book: 'Isaiah', chapter: 26, startVerse: 1, endVerse: 4),
    (book: 'Psalms', chapter: 46, startVerse: 8, endVerse: 11),
    (book: 'Colossians', chapter: 3, startVerse: 12, endVerse: 15),
  ]),
  _DailyTheme('Strength', [
    (book: 'Joshua', chapter: 1, startVerse: 5, endVerse: 9),
    (book: 'Isaiah', chapter: 41, startVerse: 8, endVerse: 10),
    (book: 'Psalms', chapter: 18, startVerse: 1, endVerse: 6),
    (book: '2 Timothy', chapter: 1, startVerse: 6, endVerse: 8),
    (book: 'Psalms', chapter: 28, startVerse: 6, endVerse: 9),
  ]),
  _DailyTheme('Gratitude', [
    (book: '1 Thessalonians', chapter: 5, startVerse: 16, endVerse: 22),
    (book: 'Psalms', chapter: 100, startVerse: 1, endVerse: 5),
    (book: 'Psalms', chapter: 107, startVerse: 1, endVerse: 8),
    (book: 'Colossians', chapter: 3, startVerse: 15, endVerse: 17),
    (book: 'Psalms', chapter: 118, startVerse: 19, endVerse: 24),
  ]),
];
