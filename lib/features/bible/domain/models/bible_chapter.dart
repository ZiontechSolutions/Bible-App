class BibleChapter {
  const BibleChapter({
    required this.id,
    required this.bookId,
    required this.chapterNumber,
    required this.verseCount,
  });

  final int id;
  final int bookId;
  final int chapterNumber;
  final int verseCount;

  @override
  String toString() {
    return 'BibleChapter('
        'id: $id, '
        'bookId: $bookId, '
        'chapterNumber: $chapterNumber, '
        'verseCount: $verseCount'
        ')';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BibleChapter &&
            other.id == id &&
            other.bookId == bookId &&
            other.chapterNumber == chapterNumber &&
            other.verseCount == verseCount;
  }

  @override
  int get hashCode {
    return Object.hash(id, bookId, chapterNumber, verseCount);
  }
}
