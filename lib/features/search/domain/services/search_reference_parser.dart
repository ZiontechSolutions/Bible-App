class BibleReference {
  const BibleReference({
    required this.bookName,
    required this.chapter,
    this.verse,
  });

  final String bookName;
  final int chapter;
  final int? verse;

  bool get isVerseReference => verse != null;

  @override
  String toString() {
    if (verse == null) {
      return '$bookName $chapter';
    }

    return '$bookName $chapter:$verse';
  }
}

class BibleBookAlias {
  const BibleBookAlias(this.canonicalName, this.aliases);

  final String canonicalName;
  final List<String> aliases;
}

class SearchReferenceParser {
  static const List<BibleBookAlias> _books = [
    BibleBookAlias('Genesis', ['genesis', 'gen', 'ge', 'gn']),
    BibleBookAlias('Exodus', ['exodus', 'exod', 'exo', 'ex']),
    BibleBookAlias('Leviticus', ['leviticus', 'lev', 'le']),
    BibleBookAlias('Numbers', ['numbers', 'num', 'nu', 'nm']),
    BibleBookAlias('Deuteronomy', ['deuteronomy', 'deut', 'deu', 'dt']),
    BibleBookAlias('Joshua', ['joshua', 'josh', 'jos']),
    BibleBookAlias('Judges', ['judges', 'judg', 'jdg', 'jg']),
    BibleBookAlias('Ruth', ['ruth', 'rut']),
    BibleBookAlias('1 Samuel', ['1 samuel', '1 sam', '1samuel', '1sam']),
    BibleBookAlias('2 Samuel', ['2 samuel', '2 sam', '2samuel', '2sam']),
    BibleBookAlias('1 Kings', ['1 kings', '1 king', '1kgs', '1kgs']),
    BibleBookAlias('2 Kings', ['2 kings', '2 king', '2kgs', '2kgs']),
    BibleBookAlias('1 Chronicles', [
      '1 chronicles',
      '1 chron',
      '1 chr',
      '1chr',
    ]),
    BibleBookAlias('2 Chronicles', [
      '2 chronicles',
      '2 chron',
      '2 chr',
      '2chr',
    ]),
    BibleBookAlias('Ezra', ['ezra', 'ezr']),
    BibleBookAlias('Nehemiah', ['nehemiah', 'neh', 'ne']),
    BibleBookAlias('Esther', ['esther', 'esth', 'est']),
    BibleBookAlias('Job', ['job']),
    BibleBookAlias('Psalms', ['psalms', 'psalm', 'ps', 'psa']),
    BibleBookAlias('Proverbs', ['proverbs', 'prov', 'pro', 'pr']),
    BibleBookAlias('Ecclesiastes', ['ecclesiastes', 'eccl', 'ecc', 'qo']),
    BibleBookAlias('Song of Solomon', [
      'song of solomon',
      'song',
      'songs',
      'song of songs',
      'sos',
    ]),
    BibleBookAlias('Isaiah', ['isaiah', 'isa', 'is']),
    BibleBookAlias('Jeremiah', ['jeremiah', 'jer', 'je']),
    BibleBookAlias('Lamentations', ['lamentations', 'lam', 'la']),
    BibleBookAlias('Ezekiel', ['ezekiel', 'ezek', 'ez']),
    BibleBookAlias('Daniel', ['daniel', 'dan', 'da']),
    BibleBookAlias('Hosea', ['hosea', 'hos', 'ho']),
    BibleBookAlias('Joel', ['joel', 'joe', 'jl']),
    BibleBookAlias('Amos', ['amos', 'amo', 'am']),
    BibleBookAlias('Obadiah', ['obadiah', 'obad', 'ob']),
    BibleBookAlias('Jonah', ['jonah', 'jon', 'jnh']),
    BibleBookAlias('Micah', ['micah', 'mic', 'mi']),
    BibleBookAlias('Nahum', ['nahum', 'nah', 'na']),
    BibleBookAlias('Habakkuk', ['habakkuk', 'hab', 'hk']),
    BibleBookAlias('Zephaniah', ['zephaniah', 'zeph', 'zep', 'zp']),
    BibleBookAlias('Haggai', ['haggai', 'hag', 'hg']),
    BibleBookAlias('Zechariah', ['zechariah', 'zech', 'zec', 'zc']),
    BibleBookAlias('Malachi', ['malachi', 'mal', 'ml']),
    BibleBookAlias('Matthew', ['matthew', 'matt', 'mt']),
    BibleBookAlias('Mark', ['mark', 'mrk', 'mk', 'mr']),
    BibleBookAlias('Luke', ['luke', 'luk', 'lk']),
    BibleBookAlias('John', ['john', 'jn', 'joh']),
    BibleBookAlias('Acts', ['acts', 'act', 'ac']),
    BibleBookAlias('Romans', ['romans', 'rom', 'ro', 'rm']),
    BibleBookAlias('1 Corinthians', [
      '1 corinthians',
      '1 cor',
      '1 corinth',
      '1corinthians',
      '1cor',
    ]),
    BibleBookAlias('2 Corinthians', [
      '2 corinthians',
      '2 cor',
      '2 corinth',
      '2corinthians',
      '2cor',
    ]),
    BibleBookAlias('Galatians', ['galatians', 'gal', 'ga']),
    BibleBookAlias('Ephesians', ['ephesians', 'eph', 'ep']),
    BibleBookAlias('Philippians', ['philippians', 'phil', 'php', 'ph']),
    BibleBookAlias('Colossians', ['colossians', 'col', 'co']),
    BibleBookAlias('1 Thessalonians', [
      '1 thessalonians',
      '1 thess',
      '1 th',
      '1thessalonians',
      '1thess',
    ]),
    BibleBookAlias('2 Thessalonians', [
      '2 thessalonians',
      '2 thess',
      '2 th',
      '2thessalonians',
      '2thess',
    ]),
    BibleBookAlias('1 Timothy', ['1 timothy', '1 tim', '1ti', '1tim']),
    BibleBookAlias('2 Timothy', ['2 timothy', '2 tim', '2ti', '2tim']),
    BibleBookAlias('Titus', ['titus', 'tit', 'ti']),
    BibleBookAlias('Philemon', ['philemon', 'philem', 'phm', 'pm']),
    BibleBookAlias('Hebrews', ['hebrews', 'heb', 'he']),
    BibleBookAlias('James', ['james', 'jas', 'jam', 'jm']),
    BibleBookAlias('1 Peter', ['1 peter', '1 pet', '1pe', '1pet']),
    BibleBookAlias('2 Peter', ['2 peter', '2 pet', '2pe', '2pet']),
    BibleBookAlias('1 John', ['1 john', '1 jn', '1jo', '1jn']),
    BibleBookAlias('2 John', ['2 john', '2 jn', '2jo', '2jn']),
    BibleBookAlias('3 John', ['3 john', '3 jn', '3jo', '3jn']),
    BibleBookAlias('Jude', ['jude', 'jud']),
    BibleBookAlias('Revelation', ['revelation', 'revelations', 'rev', 're']),
  ];

  BibleReference? parse(String input) {
    final value = input.trim();

    if (value.isEmpty) {
      return null;
    }

    final normalized = _normalize(value);

    final referencePattern = RegExp(r'^(.+?)\s+(\d+)(?::(\d+))?$');

    final match = referencePattern.firstMatch(normalized);

    if (match == null) {
      return null;
    }

    final bookPart = match.group(1)?.trim() ?? '';
    final chapterText = match.group(2);
    final verseText = match.group(3);

    if (bookPart.isEmpty || chapterText == null) {
      return null;
    }

    final book = _findBook(bookPart);

    if (book == null) {
      return null;
    }

    final chapter = int.tryParse(chapterText);

    if (chapter == null || chapter < 1) {
      return null;
    }

    final verse = verseText == null ? null : int.tryParse(verseText);

    if (verseText != null && (verse == null || verse < 1)) {
      return null;
    }

    return BibleReference(bookName: book, chapter: chapter, verse: verse);
  }

  String? parseBookOnly(String input) {
    final normalized = _normalize(input);

    if (normalized.isEmpty) {
      return null;
    }

    return _findBook(normalized);
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'\s*:\s*'), ':')
        .trim();
  }

  String? _findBook(String value) {
    for (final book in _books) {
      if (book.aliases.contains(value)) {
        return book.canonicalName;
      }
    }

    return null;
  }

  List<String> aliasesFor(String canonicalName) {
    final target = canonicalName.toLowerCase();

    for (final book in _books) {
      if (book.canonicalName.toLowerCase() == target) {
        return List.unmodifiable(book.aliases);
      }
    }

    return const [];
  }
}
