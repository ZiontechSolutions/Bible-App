class BibleReaderTarget {
  const BibleReaderTarget({
    required this.versionId,
    required this.bookId,
    required this.chapterNumber,
    required this.verseNumber,
  });

  final int versionId;
  final int bookId;
  final int chapterNumber;
  final int verseNumber;
}
