import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/bible_book.dart';
import '../../domain/models/bible_chapter.dart';
import '../../domain/models/bible_verse.dart';
import '../providers/bible_providers.dart';
import '../providers/bible_reader_provider.dart';
import '../providers/bible_reader_target.dart';
import '../providers/bible_reader_target_provider.dart';

class BibleReferenceSelectorScreen extends ConsumerStatefulWidget {
  const BibleReferenceSelectorScreen({
    super.key,
    required this.initialBookId,
    required this.initialChapterNumber,
    required this.initialVersionId,
  });

  final int initialBookId;
  final int initialChapterNumber;
  final int initialVersionId;

  @override
  ConsumerState<BibleReferenceSelectorScreen> createState() =>
      _BibleReferenceSelectorScreenState();
}

class _BibleReferenceSelectorScreenState
    extends ConsumerState<BibleReferenceSelectorScreen> {
  late _ReferenceLevel _level;

  late int _selectedBookId;
  late int _selectedChapterNumber;

  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedTestament = 'ALL';
  bool _showSwahiliNames = false;

  // Recent references are retained while this selector remains open.
  final List<_RecentReference> _recentReferences = [];

  @override
  void initState() {
    super.initState();

    // Start from the open book's chapter grid so reopening the selector is a
    // one-tap move within the same book. The app-bar action still exposes the
    // complete, searchable book catalogue.
    _level = _ReferenceLevel.chapters;
    _selectedBookId = widget.initialBookId;
    _selectedChapterNumber = widget.initialChapterNumber;
    _showSwahiliNames = ref
        .read(bibleVersionsProvider)
        .maybeWhen(
          data: (versions) => versions.any(
            (version) =>
                version.id == widget.initialVersionId &&
                version.code.toUpperCase() == 'SWA',
          ),
          orElse: () => false,
        );

    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();

    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {
      _searchQuery = _searchController.text.trim().toLowerCase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: _buildAppBar(context), body: _buildBody());
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    switch (_level) {
      case _ReferenceLevel.books:
        return AppBar(
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text('Bible References'),
          actions: [
            IconButton(
              tooltip: 'Recent references',
              onPressed: _showRecentReferences,
              icon: const Icon(Icons.history),
            ),
            IconButton(
              tooltip: _showSwahiliNames
                  ? 'Show English book names'
                  : 'Show Swahili book names',
              onPressed: () {
                setState(() {
                  _showSwahiliNames = !_showSwahiliNames;
                });
              },
              icon: const Icon(Icons.translate),
            ),
          ],
        );

      case _ReferenceLevel.chapters:
        return AppBar(
          leading: IconButton(
            tooltip: 'Close reference selector',
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
          title: Text(_selectedBookName),
          actions: [
            IconButton(
              tooltip: 'Change book',
              onPressed: _showBooks,
              icon: const Icon(Icons.menu_book_outlined),
            ),
          ],
        );

      case _ReferenceLevel.verses:
        return AppBar(
          leading: IconButton(
            tooltip: 'Back to chapters',
            onPressed: _showChapters,
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text('$_selectedBookName $_selectedChapterNumber'),
        );
    }
  }

  Widget _buildBody() {
    switch (_level) {
      case _ReferenceLevel.books:
        return _buildBookLevel();

      case _ReferenceLevel.chapters:
        return _buildChapterLevel();

      case _ReferenceLevel.verses:
        return _buildVerseLevel();
    }
  }

  // -------------------------------------------------------------------------
  // BOOK LEVEL
  // -------------------------------------------------------------------------

  Widget _buildBookLevel() {
    final booksAsync = ref.watch(bibleBooksProvider);

    return booksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _ErrorView(message: error.toString()),
      data: (books) {
        final filteredBooks = books.where((book) {
          final matchesSearch =
              _searchQuery.isEmpty ||
              _bookName(book).toLowerCase().contains(_searchQuery) ||
              book.englishName.toLowerCase().contains(_searchQuery) ||
              book.swahiliName.toLowerCase().contains(_searchQuery);

          final matchesTestament = switch (_selectedTestament) {
            'OT' => book.testament == 'OT',
            'NT' => book.testament == 'NT',
            _ => true,
          };

          return matchesSearch && matchesTestament;
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: _showSwahiliNames
                      ? 'Tafuta kitabu cha Biblia'
                      : 'Search Bible books',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: _searchController.clear,
                          icon: const Icon(Icons.clear),
                        ),
                  filled: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            _TestamentFilters(
              selectedTestament: _selectedTestament,
              onChanged: (value) {
                setState(() {
                  _selectedTestament = value;
                });
              },
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _selectedTestament == 'OT'
                          ? 'Old Testament'
                          : _selectedTestament == 'NT'
                          ? 'New Testament'
                          : 'All Bible Books',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    '${filteredBooks.length} books',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Expanded(
              child: filteredBooks.isEmpty
                  ? const Center(child: Text('No matching books found.'))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filteredBooks.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 2),
                      itemBuilder: (context, index) {
                        final book = filteredBooks[index];
                        final isCurrent = book.id == _selectedBookId;

                        return _BookRow(
                          book: book,
                          name: _bookName(book),
                          isCurrent: isCurrent,
                          onTap: () => _selectBook(book),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // CHAPTER LEVEL
  // -------------------------------------------------------------------------

  Widget _buildChapterLevel() {
    final chaptersAsync = ref.watch(bibleChaptersProvider(_selectedBookId));

    return chaptersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _ErrorView(message: error.toString()),
      data: (chapters) {
        if (chapters.isEmpty) {
          return const Center(child: Text('No chapters found for this book.'));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeading(
              title: _selectedBookName,
              subtitle: '${chapters.length} chapters · Select chapter',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: OutlinedButton.icon(
                onPressed: _showBooks,
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('Choose another book'),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final columns = _gridColumnCount(constraints.maxWidth);

                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.35,
                    ),
                    itemCount: chapters.length,
                    itemBuilder: (context, index) {
                      final chapter = chapters[index];

                      return _NumberButton(
                        number: chapter.chapterNumber,
                        selected:
                            chapter.chapterNumber == _selectedChapterNumber,
                        onTap: () => _selectChapter(chapter),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // VERSE LEVEL
  // -------------------------------------------------------------------------

  Widget _buildVerseLevel() {
    final versesAsync = ref.watch(
      bibleVersesProvider(
        BibleVerseReference(
          versionId: widget.initialVersionId,
          bookId: _selectedBookId,
          chapterNumber: _selectedChapterNumber,
        ),
      ),
    );

    return versesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _ErrorView(message: error.toString()),
      data: (verses) {
        if (verses.isEmpty) {
          return const Center(child: Text('No verses found for this chapter.'));
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SectionHeading(
              title: '$_selectedBookName $_selectedChapterNumber',
              subtitle: '${verses.length} verses · Select verse',
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final columns = _gridColumnCount(constraints.maxWidth);

                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.35,
                    ),
                    itemCount: verses.length,
                    itemBuilder: (context, index) {
                      final verse = verses[index];

                      return _NumberButton(
                        number: verse.verseNumber,
                        onTap: () => _selectVerse(verse),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // -------------------------------------------------------------------------
  // NAVIGATION
  // -------------------------------------------------------------------------

  void _selectBook(BibleBook book) {
    setState(() {
      _selectedBookId = book.id;
      _selectedChapterNumber = 1;
      _level = _ReferenceLevel.chapters;
    });

    ref.read(bibleReaderProvider.notifier).selectBook(book.id);
  }

  void _selectChapter(BibleChapter chapter) {
    setState(() {
      _selectedChapterNumber = chapter.chapterNumber;
      _level = _ReferenceLevel.verses;
    });

    ref.read(bibleReaderProvider.notifier).selectChapter(chapter.chapterNumber);
  }

  void _selectVerse(BibleVerse verse) {
    _addRecentReference(
      _RecentReference(
        bookId: verse.bookId,
        chapterNumber: verse.chapterNumber,
        verseNumber: verse.verseNumber,
      ),
    );

    ref
        .read(bibleReaderTargetProvider.notifier)
        .setTarget(
          BibleReaderTarget(
            versionId: widget.initialVersionId,
            bookId: verse.bookId,
            chapterNumber: verse.chapterNumber,
            verseNumber: verse.verseNumber,
          ),
        );

    Navigator.of(context).pop();
  }

  void _showBooks() {
    setState(() {
      _level = _ReferenceLevel.books;
    });
  }

  void _showChapters() {
    setState(() {
      _level = _ReferenceLevel.chapters;
    });
  }

  void _addRecentReference(_RecentReference reference) {
    _recentReferences.removeWhere(
      (item) =>
          item.bookId == reference.bookId &&
          item.chapterNumber == reference.chapterNumber &&
          item.verseNumber == reference.verseNumber,
    );

    _recentReferences.insert(0, reference);

    if (_recentReferences.length > 10) {
      _recentReferences.removeLast();
    }
  }

  Future<void> _showRecentReferences() async {
    if (_recentReferences.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No recent references in this selector session.'),
        ),
      );
      return;
    }

    final booksAsync = ref.read(bibleBooksProvider);
    final books = booksAsync.asData?.value ?? const <BibleBook>[];

    final selected = await showModalBottomSheet<_RecentReference>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(
                title: Text(
                  'Recent References',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ..._recentReferences.map((reference) {
                BibleBook? book;

                for (final candidate in books) {
                  if (candidate.id == reference.bookId) {
                    book = candidate;
                    break;
                  }
                }

                final bookName = book == null
                    ? 'Book ${reference.bookId}'
                    : _bookName(book);

                return ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(
                    '$bookName ${reference.chapterNumber}:'
                    '${reference.verseNumber}',
                  ),
                  onTap: () => Navigator.of(sheetContext).pop(reference),
                );
              }),
            ],
          ),
        );
      },
    );

    if (selected == null || !mounted) {
      return;
    }

    ref
        .read(bibleReaderTargetProvider.notifier)
        .setTarget(
          BibleReaderTarget(
            versionId: widget.initialVersionId,
            bookId: selected.bookId,
            chapterNumber: selected.chapterNumber,
            verseNumber: selected.verseNumber,
          ),
        );

    Navigator.of(context).pop();
  }

  String _bookName(BibleBook book) {
    return _showSwahiliNames ? book.swahiliName : book.englishName;
  }

  String get _selectedBookName {
    final booksAsync = ref.read(bibleBooksProvider);

    return booksAsync.maybeWhen(
      data: (books) {
        for (final book in books) {
          if (book.id == _selectedBookId) {
            return _bookName(book);
          }
        }

        return 'Bible';
      },
      orElse: () => 'Bible',
    );
  }

  int _gridColumnCount(double width) {
    if (width >= 1000) return 10;
    if (width >= 700) return 8;
    if (width >= 480) return 6;
    return 4;
  }
}

// ---------------------------------------------------------------------------
// TESTAMENT FILTERS
// ---------------------------------------------------------------------------

class _TestamentFilters extends StatelessWidget {
  const _TestamentFilters({
    required this.selectedTestament,
    required this.onChanged,
  });

  final String selectedTestament;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          _FilterChipButton(
            label: 'All Books',
            selected: selectedTestament == 'ALL',
            onTap: () => onChanged('ALL'),
          ),
          const SizedBox(width: 8),
          _FilterChipButton(
            label: 'Old Testament',
            selected: selectedTestament == 'OT',
            onTap: () => onChanged('OT'),
          ),
          const SizedBox(width: 8),
          _FilterChipButton(
            label: 'New Testament',
            selected: selectedTestament == 'NT',
            onTap: () => onChanged('NT'),
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

// ---------------------------------------------------------------------------
// REFERENCE LEVEL
// ---------------------------------------------------------------------------

enum _ReferenceLevel { books, chapters, verses }

class _RecentReference {
  const _RecentReference({
    required this.bookId,
    required this.chapterNumber,
    required this.verseNumber,
  });

  final int bookId;
  final int chapterNumber;
  final int verseNumber;
}

// ---------------------------------------------------------------------------
// BOOK ROW
// ---------------------------------------------------------------------------

class _BookRow extends StatelessWidget {
  const _BookRow({
    required this.book,
    required this.name,
    required this.isCurrent,
    required this.onTap,
  });

  final BibleBook book;
  final String name;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: isCurrent
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.55)
          : theme.colorScheme.surface,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
        leading: CircleAvatar(
          radius: 17,
          backgroundColor: isCurrent
              ? theme.colorScheme.primary
              : theme.colorScheme.surfaceContainerHighest,
          foregroundColor: isCurrent
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.onSurface,
          child: Text(
            '${book.canonicalNumber}',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        title: Text(
          name,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        subtitle: Text(
          book.isOldTestament ? 'Old Testament' : 'New Testament',
          style: theme.textTheme.bodySmall,
        ),
        trailing: Icon(
          isCurrent ? Icons.check_circle : Icons.chevron_right,
          color: isCurrent ? theme.colorScheme.primary : null,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// SECTION HEADING
// ---------------------------------------------------------------------------

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// NUMBER BUTTON
// ---------------------------------------------------------------------------

class _NumberButton extends StatelessWidget {
  const _NumberButton({
    required this.number,
    required this.onTap,
    this.selected = false,
  });

  final int number;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: selected
          ? theme.colorScheme.primary
          : theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Center(
          child: Text(
            '$number',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: selected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// ERROR
// ---------------------------------------------------------------------------

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(message, textAlign: TextAlign.center),
      ),
    );
  }
}
