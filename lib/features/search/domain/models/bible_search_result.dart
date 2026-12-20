class BibleSearchResult {
  const BibleSearchResult({
    required this.versionId,
    required this.versionCode,
    required this.versionName,
    required this.bookId,
    required this.bookName,
    required this.swahiliBookName,
    required this.testament,
    required this.chapterNumber,
    required this.verseNumber,
    required this.text,
  });

  final int versionId;
  final String versionCode;
  final String versionName;
  final int bookId;
  final String bookName;
  final String swahiliBookName;
  final String testament;
  final int chapterNumber;
  final int verseNumber;
  final String text;

  String get displayBookName =>
      versionCode.toUpperCase() == 'SWA' && swahiliBookName.isNotEmpty
      ? swahiliBookName
      : bookName;

  String get reference => '$displayBookName $chapterNumber:$verseNumber';

  String get translationLabel {
    final code = versionCode.toUpperCase();

    if (code == 'KJV') {
      return 'KJV';
    }

    if (code == 'SWA' || code == 'SW') {
      return 'Swahili';
    }

    return versionName;
  }

  @override
  String toString() {
    return 'BibleSearchResult('
        'versionId: $versionId, '
        'versionCode: $versionCode, '
        'bookId: $bookId, '
        'bookName: $bookName, '
        'chapterNumber: $chapterNumber, '
        'verseNumber: $verseNumber'
        ')';
  }
}
