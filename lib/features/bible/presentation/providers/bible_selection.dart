enum BibleDisplayMode { kjv, swahili, parallel }

class BibleSelection {
  const BibleSelection({
    required this.versionId,
    required this.bookId,
    required this.chapterNumber,
    this.displayMode = BibleDisplayMode.kjv,
  });

  final int versionId;
  final int bookId;
  final int chapterNumber;
  final BibleDisplayMode displayMode;

  BibleSelection copyWith({
    int? versionId,
    int? bookId,
    int? chapterNumber,
    BibleDisplayMode? displayMode,
  }) {
    return BibleSelection(
      versionId: versionId ?? this.versionId,
      bookId: bookId ?? this.bookId,
      chapterNumber: chapterNumber ?? this.chapterNumber,
      displayMode: displayMode ?? this.displayMode,
    );
  }
}
