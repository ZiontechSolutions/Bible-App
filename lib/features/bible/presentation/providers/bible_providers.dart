import 'package:bible_app/features/bible/presentation/providers/bible_reader_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../domain/models/bible_book.dart';
import '../../domain/models/bible_chapter.dart';
import '../../domain/models/bible_version.dart';
import '../../domain/models/bible_verse.dart';
import 'bible_selection.dart';

/// All Bible versions available in the bundled database.
final bibleVersionsProvider = FutureProvider<List<BibleVersion>>((ref) async {
  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getVersions();
});

/// The default Bible version defined by the bundled database.
final defaultBibleVersionProvider = FutureProvider<BibleVersion>((ref) async {
  final repository = ref.watch(bibleRepositoryProvider);

  final version = await repository.getDefaultVersion();

  if (version == null) {
    throw StateError(
      'No default Bible version is defined in the Bible database.',
    );
  }

  return version;
});

/// All 66 Bible books in canonical order.
final bibleBooksProvider = FutureProvider<List<BibleBook>>((ref) async {
  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getBooks();
});

/// Old Testament books.
final oldTestamentBooksProvider = FutureProvider<List<BibleBook>>((ref) async {
  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getBooksByTestament('OT');
});

/// New Testament books.
final newTestamentBooksProvider = FutureProvider<List<BibleBook>>((ref) async {
  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getBooksByTestament('NT');
});

/// Books filtered by testament.
///
/// Supported values:
/// - OT
/// - NT
final booksByTestamentProvider = FutureProvider.family<List<BibleBook>, String>(
  (ref, testament) async {
    final repository = ref.watch(bibleRepositoryProvider);

    return repository.getBooksByTestament(testament);
  },
);

/// Find a specific book by its database ID.
final bibleBookProvider = FutureProvider.family<BibleBook?, int>((
  ref,
  bookId,
) async {
  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getBook(bookId);
});

/// Chapters belonging to a book.
///
/// Chapter counts and verse counts are obtained dynamically from
/// the bundled Bible database.
final bibleChaptersProvider = FutureProvider.family<List<BibleChapter>, int>((
  ref,
  bookId,
) async {
  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getChapters(bookId);
});

/// A specific chapter.
final bibleChapterProvider =
    FutureProvider.family<BibleChapter?, BibleChapterReference>((
      ref,
      reference,
    ) async {
      final repository = ref.watch(bibleRepositoryProvider);

      return repository.getChapter(reference.bookId, reference.chapterNumber);
    });

/// Verses for a particular Bible version, book and chapter.
final bibleVersesProvider =
    FutureProvider.family<List<BibleVerse>, BibleVerseReference>((
      ref,
      reference,
    ) async {
      final repository = ref.watch(bibleRepositoryProvider);

      return repository.getVerses(
        versionId: reference.versionId,
        bookId: reference.bookId,
        chapterNumber: reference.chapterNumber,
      );
    });

/// KJV and Swahili verses for the same chapter.
final parallelBibleVersesProvider =
    FutureProvider.family<List<BibleVerse>, ParallelBibleReference>((
      ref,
      reference,
    ) async {
      final repository = ref.watch(bibleRepositoryProvider);

      return repository.getParallelVerses(
        versionIds: reference.versionIds,
        bookId: reference.bookId,
        chapterNumber: reference.chapterNumber,
      );
    });

/// User-selected pair for the parallel reader. An empty value means use the
/// available default pair (KJV and Swahili).
final parallelVersionSelectionProvider =
    NotifierProvider<ParallelVersionSelectionNotifier, List<int>>(
      ParallelVersionSelectionNotifier.new,
    );

class ParallelVersionSelectionNotifier extends Notifier<List<int>> {
  @override
  List<int> build() => const [];

  void setVersions(List<int> versionIds) {
    final unique = versionIds.toSet().toList();
    if (unique.length != 2) return;
    state = List.unmodifiable(unique);
  }
}

/// Whether to render Jesus' words in red in KJV verses, when present in the
/// supplied red-letter New Testament source.
final redLetterModeProvider = NotifierProvider<RedLetterModeNotifier, bool>(
  RedLetterModeNotifier.new,
);

class RedLetterModeNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void toggle() => state = !state;
}

/// Verse nearest the top of the reader viewport in the active chapter.
final currentReadingVerseProvider =
    NotifierProvider<CurrentReadingVerseNotifier, int>(
      CurrentReadingVerseNotifier.new,
    );

class CurrentReadingVerseNotifier extends Notifier<int> {
  @override
  int build() => 1;

  void setVerse(int verseNumber) {
    if (verseNumber > 0 && state != verseNumber) state = verseNumber;
  }
}

/// A specific verse.
final bibleVerseProvider =
    FutureProvider.family<BibleVerse?, BibleSpecificVerseReference>((
      ref,
      reference,
    ) async {
      final repository = ref.watch(bibleRepositoryProvider);

      return repository.getVerse(
        versionId: reference.versionId,
        bookId: reference.bookId,
        chapterNumber: reference.chapterNumber,
        verseNumber: reference.verseNumber,
      );
    });

/// Current Bible selection.
///
/// The initial selection is obtained from the actual default version
/// and first book in the bundled Bible database.
final bibleSelectionProvider =
    AsyncNotifierProvider<BibleSelectionNotifier, BibleSelection>(
      BibleSelectionNotifier.new,
    );

class BibleSelectionNotifier extends AsyncNotifier<BibleSelection> {
  @override
  Future<BibleSelection> build() async {
    final repository = ref.watch(bibleRepositoryProvider);

    final defaultVersion = await repository.getDefaultVersion();

    if (defaultVersion == null) {
      throw StateError(
        'No default Bible version is defined in the Bible database.',
      );
    }

    final books = await repository.getBooks();

    if (books.isEmpty) {
      throw StateError('The Bible database contains no books.');
    }

    return BibleSelection(
      versionId: defaultVersion.id,
      bookId: books.first.id,
      chapterNumber: 1,
      displayMode: BibleDisplayMode.kjv,
    );
  }

  void selectVersion(int versionId) {
    final current = _currentSelection;

    if (current == null) {
      return;
    }

    state = AsyncData(current.copyWith(versionId: versionId));
  }

  void selectBook(int bookId) {
    final current = _currentSelection;

    if (current == null) {
      return;
    }

    state = AsyncData(current.copyWith(bookId: bookId, chapterNumber: 1));
  }

  void selectChapter(int chapterNumber) {
    final current = _currentSelection;

    if (current == null) {
      return;
    }

    state = AsyncData(current.copyWith(chapterNumber: chapterNumber));
  }

  void setDisplayMode(BibleDisplayMode displayMode) {
    final current = _currentSelection;

    if (current == null) {
      return;
    }

    state = AsyncData(current.copyWith(displayMode: displayMode));
  }

  BibleSelection? get _currentSelection {
    if (!state.hasValue) {
      return null;
    }

    return state.value;
  }
}

/// Reference used when requesting a chapter.
class BibleChapterReference {
  const BibleChapterReference({
    required this.bookId,
    required this.chapterNumber,
  });

  final int bookId;
  final int chapterNumber;

  @override
  bool operator ==(Object other) {
    return other is BibleChapterReference &&
        other.bookId == bookId &&
        other.chapterNumber == chapterNumber;
  }

  @override
  int get hashCode => Object.hash(bookId, chapterNumber);
}

/// Reference used when requesting all verses in a chapter.
class BibleVerseReference {
  const BibleVerseReference({
    required this.versionId,
    required this.bookId,
    required this.chapterNumber,
  });

  final int versionId;
  final int bookId;
  final int chapterNumber;

  @override
  bool operator ==(Object other) {
    return other is BibleVerseReference &&
        other.versionId == versionId &&
        other.bookId == bookId &&
        other.chapterNumber == chapterNumber;
  }

  @override
  int get hashCode => Object.hash(versionId, bookId, chapterNumber);
}

/// Reference used when requesting one specific verse.
class BibleSpecificVerseReference {
  const BibleSpecificVerseReference({
    required this.versionId,
    required this.bookId,
    required this.chapterNumber,
    required this.verseNumber,
  });

  final int versionId;
  final int bookId;
  final int chapterNumber;
  final int verseNumber;

  @override
  bool operator ==(Object other) {
    return other is BibleSpecificVerseReference &&
        other.versionId == versionId &&
        other.bookId == bookId &&
        other.chapterNumber == chapterNumber &&
        other.verseNumber == verseNumber;
  }

  @override
  int get hashCode =>
      Object.hash(versionId, bookId, chapterNumber, verseNumber);
}

/// Reference used when requesting parallel Bible text.
class ParallelBibleReference {
  const ParallelBibleReference({
    required this.versionIds,
    required this.bookId,
    required this.chapterNumber,
  });

  final List<int> versionIds;
  final int bookId;
  final int chapterNumber;

  @override
  bool operator ==(Object other) {
    return other is ParallelBibleReference &&
        _listEquals(other.versionIds, versionIds) &&
        other.bookId == bookId &&
        other.chapterNumber == chapterNumber;
  }

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(versionIds), bookId, chapterNumber);

  static bool _listEquals(List<int> first, List<int> second) {
    if (first.length != second.length) {
      return false;
    }

    for (var i = 0; i < first.length; i++) {
      if (first[i] != second[i]) {
        return false;
      }
    }

    return true;
  }
}

/// The currently selected Bible book.
final currentBibleBookProvider = FutureProvider<BibleBook?>((ref) async {
  final readerState = await ref.watch(bibleReaderProvider.future);

  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getBook(readerState.selection.bookId);
});

/// Chapters for the currently selected Bible book.
final currentBibleChaptersProvider = FutureProvider<List<BibleChapter>>((
  ref,
) async {
  final readerState = await ref.watch(bibleReaderProvider.future);

  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getChapters(readerState.selection.bookId);
});

/// Verses for the currently selected chapter and version.
final currentBibleVersesProvider = FutureProvider<List<BibleVerse>>((
  ref,
) async {
  final readerState = await ref.watch(bibleReaderProvider.future);

  final repository = ref.watch(bibleRepositoryProvider);

  return repository.getVerses(
    versionId: readerState.selection.versionId,
    bookId: readerState.selection.bookId,
    chapterNumber: readerState.selection.chapterNumber,
  );
});

/// KJV and Swahili verses for the currently selected chapter.
final currentParallelBibleVersesProvider = FutureProvider<List<BibleVerse>>((
  ref,
) async {
  final readerState = await ref.watch(bibleReaderProvider.future);
  final versions = await ref.watch(bibleVersionsProvider.future);
  final repository = ref.watch(bibleRepositoryProvider);

  final selectedIds = ref.watch(parallelVersionSelectionProvider);
  final defaultIds = <int>[
    for (final code in const ['KJV', 'SWA'])
      if (versions.any((version) => version.code == code))
        versions.firstWhere((version) => version.code == code).id,
  ];
  final versionIds = selectedIds.length == 2 ? selectedIds : defaultIds;
  if (versionIds.length != 2 || versionIds.toSet().length != 2) {
    return const <BibleVerse>[];
  }

  return repository.getParallelVerses(
    versionIds: versionIds,
    bookId: readerState.selection.bookId,
    chapterNumber: readerState.selection.chapterNumber,
  );
});
