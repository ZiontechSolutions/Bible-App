import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../domain/models/bible_book.dart';
import '../../domain/models/bible_chapter.dart';
import 'bible_reader_state.dart';
import 'bible_selection.dart';

final bibleReaderProvider =
    AsyncNotifierProvider<BibleReaderNotifier, BibleReaderState>(
      BibleReaderNotifier.new,
    );

class BibleReaderNotifier extends AsyncNotifier<BibleReaderState> {
  @override
  Future<BibleReaderState> build() async {
    final repository = ref.watch(bibleRepositoryProvider);

    final versions = await repository.getVersions();
    final defaultVersion = await repository.getDefaultVersion();

    if (defaultVersion == null) {
      throw StateError(
        'No default Bible version is defined in the Bible database.',
      );
    }

    // Restore the user's last selected Bible version when it is still
    // available in the bundled Bible database. Fall back safely to the
    // database default if the saved value is missing or invalid.
    final settingsRepository = ref.watch(settingsRepositoryProvider);
    final savedVersionSetting = await settingsRepository.getByKey(
      'preferred_bible_version_id',
    );
    final savedVersionId = int.tryParse(savedVersionSetting?.value ?? '');
    var selectedVersion = defaultVersion;

    if (savedVersionId != null) {
      for (final version in versions) {
        if (version.id == savedVersionId) {
          selectedVersion = version;
          break;
        }
      }
    }

    final books = await repository.getBooks();

    if (books.isEmpty) {
      throw StateError('The Bible database contains no books.');
    }

    final savedBookSetting = await settingsRepository.getByKey(
      'last_read_book_id',
    );
    final savedChapterSetting = await settingsRepository.getByKey(
      'last_read_chapter_number',
    );
    final savedBookId = int.tryParse(savedBookSetting?.value ?? '');
    final savedChapter = int.tryParse(savedChapterSetting?.value ?? '');
    final savedBooks = books.where((book) => book.id == savedBookId).toList();
    final selectedBook = savedBooks.isEmpty ? books.first : savedBooks.first;
    final chapters = await repository.getChapters(selectedBook.id);

    if (chapters.isEmpty) {
      throw StateError('The selected Bible book contains no chapters.');
    }

    final savedChapters = chapters
        .where((chapter) => chapter.chapterNumber == savedChapter)
        .toList();
    final selectedChapter = savedChapters.isEmpty
        ? chapters.first
        : savedChapters.first;
    final bookIndex = books.indexWhere((book) => book.id == selectedBook.id);
    final selection = BibleSelection(
      versionId: selectedVersion.id,
      bookId: selectedBook.id,
      chapterNumber: selectedChapter.chapterNumber,
      displayMode: BibleDisplayMode.kjv,
    );

    return BibleReaderState(
      selection: selection,
      canGoPrevious: _hasPreviousChapter(
        books: books,
        currentBookIndex: bookIndex,
        chapters: chapters,
        currentChapterNumber: selectedChapter.chapterNumber,
      ),
      canGoNext: _hasNextChapter(
        books: books,
        currentBookIndex: bookIndex,
        chapters: chapters,
        currentChapterNumber: selectedChapter.chapterNumber,
      ),
    );
  }

  Future<void> selectVersion(int versionId) async {
    final current = _currentState;

    if (current == null) {
      return;
    }

    final repository = ref.read(bibleRepositoryProvider);

    final versions = await repository.getVersions();

    final exists = versions.any((version) => version.id == versionId);

    if (!exists) {
      throw ArgumentError('Bible version $versionId does not exist.');
    }

    // Persist the version before publishing it as the active selection.
    // This makes the reader reopen in the same version after an app restart.
    await ref
        .read(settingsRepositoryProvider)
        .setValue(
          key: 'preferred_bible_version_id',
          value: versionId.toString(),
          valueType: 'int',
        );

    state = AsyncData(
      current.copyWith(
        selection: current.selection.copyWith(versionId: versionId),
      ),
    );
  }

  Future<void> selectBook(int bookId) async {
    final current = _currentState;

    if (current == null) {
      return;
    }

    final repository = ref.read(bibleRepositoryProvider);

    final book = await repository.getBook(bookId);

    if (book == null) {
      throw ArgumentError('Bible book $bookId does not exist.');
    }

    final chapters = await repository.getChapters(book.id);

    if (chapters.isEmpty) {
      throw StateError('Bible book ${book.englishName} contains no chapters.');
    }

    final firstChapter = chapters.first.chapterNumber;
    await _persistLocation(book.id, firstChapter);

    final books = await repository.getBooks();

    final currentBookIndex = books.indexWhere((item) => item.id == book.id);

    if (currentBookIndex == -1) {
      throw StateError(
        'Selected Bible book is not present '
        'in the canonical book list.',
      );
    }

    state = AsyncData(
      current.copyWith(
        selection: current.selection.copyWith(
          bookId: book.id,
          chapterNumber: firstChapter,
        ),
        canGoPrevious: currentBookIndex > 0,
        canGoNext: _hasNextChapter(
          books: books,
          currentBookIndex: currentBookIndex,
          chapters: chapters,
          currentChapterNumber: firstChapter,
        ),
      ),
    );
  }

  Future<void> selectChapter(int chapterNumber) async {
    final current = _currentState;

    if (current == null) {
      return;
    }

    final repository = ref.read(bibleRepositoryProvider);

    final chapters = await repository.getChapters(current.selection.bookId);

    final chapterExists = chapters.any(
      (chapter) => chapter.chapterNumber == chapterNumber,
    );

    if (!chapterExists) {
      throw ArgumentError(
        'Chapter $chapterNumber does not exist '
        'in book ${current.selection.bookId}.',
      );
    }
    await _persistLocation(current.selection.bookId, chapterNumber);

    final books = await repository.getBooks();

    final currentBookIndex = books.indexWhere(
      (book) => book.id == current.selection.bookId,
    );

    if (currentBookIndex == -1) {
      throw StateError(
        'Current Bible book is not present '
        'in the canonical book list.',
      );
    }

    state = AsyncData(
      current.copyWith(
        selection: current.selection.copyWith(chapterNumber: chapterNumber),
        canGoPrevious: _hasPreviousChapter(
          books: books,
          currentBookIndex: currentBookIndex,
          chapters: chapters,
          currentChapterNumber: chapterNumber,
        ),
        canGoNext: _hasNextChapter(
          books: books,
          currentBookIndex: currentBookIndex,
          chapters: chapters,
          currentChapterNumber: chapterNumber,
        ),
      ),
    );
  }

  Future<void> setDisplayMode(BibleDisplayMode displayMode) async {
    final current = _currentState;

    if (current == null) {
      return;
    }

    state = AsyncData(
      current.copyWith(
        selection: current.selection.copyWith(displayMode: displayMode),
      ),
    );
  }

  Future<void> goToPreviousChapter() async {
    final current = _currentState;

    if (current == null || !current.canGoPrevious) {
      return;
    }

    final repository = ref.read(bibleRepositoryProvider);

    final books = await repository.getBooks();

    final currentBookIndex = books.indexWhere(
      (book) => book.id == current.selection.bookId,
    );

    if (currentBookIndex == -1) {
      throw StateError(
        'Current Bible book is not present '
        'in the canonical book list.',
      );
    }

    final chapters = await repository.getChapters(current.selection.bookId);

    final chapterIndex = chapters.indexWhere(
      (chapter) => chapter.chapterNumber == current.selection.chapterNumber,
    );

    if (chapterIndex == -1) {
      throw StateError(
        'Current chapter is not present '
        'in the selected book.',
      );
    }

    if (chapterIndex > 0) {
      final previousChapter = chapters[chapterIndex - 1];
      await _persistLocation(
        current.selection.bookId,
        previousChapter.chapterNumber,
      );

      state = AsyncData(
        current.copyWith(
          selection: current.selection.copyWith(
            chapterNumber: previousChapter.chapterNumber,
          ),
          canGoPrevious: _hasPreviousChapter(
            books: books,
            currentBookIndex: currentBookIndex,
            chapters: chapters,
            currentChapterNumber: previousChapter.chapterNumber,
          ),
          canGoNext: true,
        ),
      );

      return;
    }

    if (currentBookIndex == 0) {
      return;
    }

    final previousBook = books[currentBookIndex - 1];

    final previousBookChapters = await repository.getChapters(previousBook.id);

    if (previousBookChapters.isEmpty) {
      throw StateError('Previous Bible book contains no chapters.');
    }

    final previousChapter = previousBookChapters.last;
    await _persistLocation(previousBook.id, previousChapter.chapterNumber);

    state = AsyncData(
      current.copyWith(
        selection: current.selection.copyWith(
          bookId: previousBook.id,
          chapterNumber: previousChapter.chapterNumber,
        ),
        canGoPrevious: _hasPreviousChapter(
          books: books,
          currentBookIndex: currentBookIndex - 1,
          chapters: previousBookChapters,
          currentChapterNumber: previousChapter.chapterNumber,
        ),
        canGoNext: true,
      ),
    );
  }

  Future<void> goToNextChapter() async {
    final current = _currentState;

    if (current == null || !current.canGoNext) {
      return;
    }

    final repository = ref.read(bibleRepositoryProvider);

    final books = await repository.getBooks();

    final currentBookIndex = books.indexWhere(
      (book) => book.id == current.selection.bookId,
    );

    if (currentBookIndex == -1) {
      throw StateError(
        'Current Bible book is not present '
        'in the canonical book list.',
      );
    }

    final chapters = await repository.getChapters(current.selection.bookId);

    final chapterIndex = chapters.indexWhere(
      (chapter) => chapter.chapterNumber == current.selection.chapterNumber,
    );

    if (chapterIndex == -1) {
      throw StateError(
        'Current chapter is not present '
        'in the selected book.',
      );
    }

    if (chapterIndex < chapters.length - 1) {
      final nextChapter = chapters[chapterIndex + 1];
      await _persistLocation(
        current.selection.bookId,
        nextChapter.chapterNumber,
      );

      state = AsyncData(
        current.copyWith(
          selection: current.selection.copyWith(
            chapterNumber: nextChapter.chapterNumber,
          ),
          canGoPrevious: true,
          canGoNext: _hasNextChapter(
            books: books,
            currentBookIndex: currentBookIndex,
            chapters: chapters,
            currentChapterNumber: nextChapter.chapterNumber,
          ),
        ),
      );

      return;
    }

    if (currentBookIndex >= books.length - 1) {
      return;
    }

    final nextBook = books[currentBookIndex + 1];

    final nextBookChapters = await repository.getChapters(nextBook.id);

    if (nextBookChapters.isEmpty) {
      throw StateError('Next Bible book contains no chapters.');
    }

    final nextChapter = nextBookChapters.first;
    await _persistLocation(nextBook.id, nextChapter.chapterNumber);

    state = AsyncData(
      current.copyWith(
        selection: current.selection.copyWith(
          bookId: nextBook.id,
          chapterNumber: nextChapter.chapterNumber,
        ),
        canGoPrevious: true,
        canGoNext: _hasNextChapter(
          books: books,
          currentBookIndex: currentBookIndex + 1,
          chapters: nextBookChapters,
          currentChapterNumber: nextChapter.chapterNumber,
        ),
      ),
    );
  }

  /// Opens the Bible reader at a specific
  /// version, book and chapter.
  ///
  /// The verse number is intentionally handled
  /// by the reader UI as a scroll target rather
  /// than being part of BibleSelection.
  Future<void> openAt({
    required int versionId,
    required int bookId,
    required int chapterNumber,
  }) async {
    final current = _currentState;

    if (current == null) {
      return;
    }

    final repository = ref.read(bibleRepositoryProvider);

    final versions = await repository.getVersions();

    final versionExists = versions.any((version) => version.id == versionId);

    if (!versionExists) {
      throw ArgumentError('Bible version $versionId does not exist.');
    }

    final books = await repository.getBooks();

    final bookIndex = books.indexWhere((book) => book.id == bookId);

    if (bookIndex == -1) {
      throw ArgumentError('Bible book $bookId does not exist.');
    }

    final chapters = await repository.getChapters(bookId);

    if (chapters.isEmpty) {
      throw StateError('Bible book $bookId contains no chapters.');
    }

    final chapterExists = chapters.any(
      (chapter) => chapter.chapterNumber == chapterNumber,
    );

    if (!chapterExists) {
      throw ArgumentError(
        'Chapter $chapterNumber does not exist '
        'in Bible book $bookId.',
      );
    }

    await ref
        .read(settingsRepositoryProvider)
        .setValue(
          key: 'preferred_bible_version_id',
          value: versionId.toString(),
          valueType: 'int',
        );
    await _persistLocation(bookId, chapterNumber);

    state = AsyncData(
      BibleReaderState(
        selection: BibleSelection(
          versionId: versionId,
          bookId: bookId,
          chapterNumber: chapterNumber,
          displayMode: current.selection.displayMode,
        ),
        canGoPrevious: _hasPreviousChapter(
          books: books,
          currentBookIndex: bookIndex,
          chapters: chapters,
          currentChapterNumber: chapterNumber,
        ),
        canGoNext: _hasNextChapter(
          books: books,
          currentBookIndex: bookIndex,
          chapters: chapters,
          currentChapterNumber: chapterNumber,
        ),
      ),
    );
  }

  BibleReaderState? get _currentState {
    if (!state.hasValue) {
      return null;
    }

    return state.value;
  }

  Future<void> _persistLocation(int bookId, int chapterNumber) async {
    final settings = ref.read(settingsRepositoryProvider);
    await settings.setValue(
      key: 'last_read_book_id',
      value: '$bookId',
      valueType: 'int',
    );
    await settings.setValue(
      key: 'last_read_chapter_number',
      value: '$chapterNumber',
      valueType: 'int',
    );
  }

  bool _hasPreviousChapter({
    required List<BibleBook> books,
    required int currentBookIndex,
    required List<BibleChapter> chapters,
    required int currentChapterNumber,
  }) {
    if (chapters.isEmpty) {
      return false;
    }

    if (currentChapterNumber > chapters.first.chapterNumber) {
      return true;
    }

    return currentBookIndex > 0;
  }

  bool _hasNextChapter({
    required List<BibleBook> books,
    required int currentBookIndex,
    required List<BibleChapter> chapters,
    required int currentChapterNumber,
  }) {
    if (chapters.isEmpty) {
      return false;
    }

    if (currentChapterNumber < chapters.last.chapterNumber) {
      return true;
    }

    return currentBookIndex < books.length - 1;
  }
}
