import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers/repository_providers.dart';
import '../../../core/providers/database_providers.dart';
import '../../bible/domain/models/bible_verse.dart';
import '../../bible/presentation/providers/bible_reader_target.dart';
import '../../bible/presentation/providers/bible_reader_target_provider.dart';
import '../../search/domain/services/search_reference_parser.dart';
import 'reader_tools_provider.dart';

typedef VerseAddress = ({int book, int chapter, int verse});

// Curated thematic and direct quotation links, available offline.
const _crossReferences = <(VerseAddress, VerseAddress)>[
  ((book: 1, chapter: 1, verse: 1), (book: 43, chapter: 1, verse: 1)),
  ((book: 1, chapter: 1, verse: 1), (book: 58, chapter: 11, verse: 3)),
  ((book: 1, chapter: 2, verse: 2), (book: 58, chapter: 4, verse: 4)),
  ((book: 2, chapter: 20, verse: 8), (book: 3, chapter: 23, verse: 3)),
  ((book: 2, chapter: 20, verse: 8), (book: 42, chapter: 4, verse: 16)),
  ((book: 2, chapter: 20, verse: 13), (book: 40, chapter: 5, verse: 21)),
  ((book: 3, chapter: 19, verse: 18), (book: 40, chapter: 22, verse: 39)),
  ((book: 5, chapter: 6, verse: 4), (book: 41, chapter: 12, verse: 29)),
  ((book: 5, chapter: 6, verse: 5), (book: 40, chapter: 22, verse: 37)),
  ((book: 19, chapter: 23, verse: 1), (book: 43, chapter: 10, verse: 11)),
  ((book: 19, chapter: 51, verse: 10), (book: 26, chapter: 36, verse: 26)),
  ((book: 19, chapter: 119, verse: 105), (book: 61, chapter: 1, verse: 19)),
  ((book: 23, chapter: 53, verse: 5), (book: 60, chapter: 2, verse: 24)),
  ((book: 23, chapter: 53, verse: 7), (book: 44, chapter: 8, verse: 32)),
  ((book: 23, chapter: 61, verse: 1), (book: 42, chapter: 4, verse: 18)),
  ((book: 24, chapter: 31, verse: 31), (book: 58, chapter: 8, verse: 8)),
  ((book: 26, chapter: 36, verse: 26), (book: 43, chapter: 3, verse: 5)),
  ((book: 27, chapter: 7, verse: 13), (book: 40, chapter: 24, verse: 30)),
  ((book: 27, chapter: 7, verse: 10), (book: 66, chapter: 20, verse: 12)),
  ((book: 27, chapter: 8, verse: 14), (book: 27, chapter: 9, verse: 24)),
  ((book: 39, chapter: 3, verse: 1), (book: 40, chapter: 11, verse: 10)),
  ((book: 40, chapter: 5, verse: 17), (book: 45, chapter: 3, verse: 31)),
  ((book: 40, chapter: 24, verse: 30), (book: 66, chapter: 1, verse: 7)),
  ((book: 40, chapter: 24, verse: 36), (book: 44, chapter: 1, verse: 7)),
  ((book: 43, chapter: 3, verse: 16), (book: 45, chapter: 5, verse: 8)),
  ((book: 43, chapter: 14, verse: 15), (book: 62, chapter: 5, verse: 3)),
  ((book: 43, chapter: 14, verse: 3), (book: 52, chapter: 4, verse: 16)),
  ((book: 45, chapter: 3, verse: 23), (book: 45, chapter: 6, verse: 23)),
  ((book: 45, chapter: 12, verse: 2), (book: 50, chapter: 4, verse: 8)),
  ((book: 46, chapter: 13, verse: 4), (book: 62, chapter: 4, verse: 8)),
  ((book: 48, chapter: 5, verse: 22), (book: 43, chapter: 15, verse: 5)),
  ((book: 55, chapter: 3, verse: 16), (book: 61, chapter: 1, verse: 21)),
  ((book: 58, chapter: 11, verse: 1), (book: 35, chapter: 2, verse: 4)),
  ((book: 59, chapter: 2, verse: 17), (book: 49, chapter: 2, verse: 10)),
  ((book: 66, chapter: 14, verse: 12), (book: 2, chapter: 20, verse: 8)),
  ((book: 66, chapter: 21, verse: 4), (book: 23, chapter: 25, verse: 8)),
];

void openReaderTarget(
  BuildContext context,
  WidgetRef ref,
  BibleReaderTarget target,
) {
  ref.read(bibleReaderTargetProvider.notifier).setTarget(target);
  context.go('/bible');
}

class VerseLinksSheet extends ConsumerStatefulWidget {
  const VerseLinksSheet({required this.verse, super.key});
  final BibleVerse verse;

  @override
  ConsumerState<VerseLinksSheet> createState() => _VerseLinksSheetState();
}

class _VerseLinksSheetState extends ConsumerState<VerseLinksSheet> {
  late Future<List<({VerseAddress address, bool personal, String note})>>
  _links;

  @override
  void initState() {
    super.initState();
    _links = _load();
  }

  VerseAddress get _source => (
    book: widget.verse.bookId,
    chapter: widget.verse.chapterNumber,
    verse: widget.verse.verseNumber,
  );

  Future<List<({VerseAddress address, bool personal, String note})>>
  _load() async {
    final s = _source;
    final rows = await ref
        .read(readerToolsStoreProvider)
        .links(s.book, s.chapter, s.verse);
    final personal = <VerseAddress, String>{
      for (final r in rows)
        (
          book: r['target_book'] as int,
          chapter: r['target_chapter'] as int,
          verse: r['target_verse'] as int,
        ): r['label'] as String,
    };
    final all = <VerseAddress>{...personal.keys};
    for (final pair in _crossReferences) {
      if (pair.$1 == s) all.add(pair.$2);
      if (pair.$2 == s) all.add(pair.$1);
    }
    final suggested = <VerseAddress>{};
    if (!mounted) return [];
    final words =
        RegExp(r'[\p{L}]+', unicode: true)
            .allMatches(widget.verse.text)
            .map((m) => m.group(0)!.toLowerCase())
            .where((w) => w.length >= 5 && !_commonWords.contains(w))
            .toSet()
            .toList()
          ..sort((a, b) => b.length.compareTo(a.length));
    if (words.isNotEmpty) {
      final query = words.take(3).map((w) => '"$w"').join(' OR ');
      try {
        final rows = await ref.read(bibleDatabaseProvider).database.query(
          'SELECT book_id, chapter_number, verse_number FROM verses_fts '
          'WHERE verses_fts MATCH ? AND version_id = ? ORDER BY rank LIMIT 16',
          [query, widget.verse.versionId],
        );
        for (final row in rows) {
          final a = (
            book: row['book_id'] as int,
            chapter: row['chapter_number'] as int,
            verse: row['verse_number'] as int,
          );
          if (a != s && !all.contains(a) && suggested.length < 8)
            suggested.add(a);
        }
      } catch (_) {
        // Curated and personal references remain available without FTS.
      }
    }
    return [
      for (final a in all)
        (
          address: a,
          personal: personal.containsKey(a),
          note: personal[a] ?? '',
        ),
      for (final a in suggested)
        (address: a, personal: false, note: 'Suggested from shared words'),
    ];
  }

  static const _commonWords = {
    'shall',
    'their',
    'there',
    'which',
    'these',
    'those',
    'would',
    'could',
    'about',
    'after',
    'before',
    'therefore',
    'wherefore',
    'every',
    'them',
    'because',
    'unto',
    'again',
    'katika',
    'kwamba',
    'kuwa',
    'hivyo',
    'pamoja',
    'wakati',
    'wote',
    'hata',
    'yake',
    'wake',
  };

  Future<void> _add() async {
    final input = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Link another verse'),
        content: TextField(
          controller: input,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Reference',
            hintText: 'John 3:16',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, input.text),
            child: const Text('Find'),
          ),
        ],
      ),
    );
    input.dispose();
    if (!mounted || value == null) return;
    final repo = ref.read(bibleRepositoryProvider);
    final books = await repo.getBooks();
    if (!mounted) return;
    var reference = SearchReferenceParser().parse(value);
    if (reference == null) {
      final parts = RegExp(r'^\s*(.+?)\s+(\d+):(\d+)\s*$').firstMatch(value);
      if (parts != null) {
        final name = parts.group(1)!.toLowerCase();
        final localized = books
            .where((b) => b.swahiliName.toLowerCase() == name)
            .firstOrNull;
        final chapter = int.tryParse(parts.group(2)!);
        final verse = int.tryParse(parts.group(3)!);
        if (localized != null &&
            chapter != null &&
            chapter > 0 &&
            verse != null &&
            verse > 0) {
          reference = BibleReference(
            bookName: localized.englishName,
            chapter: chapter,
            verse: verse,
          );
        }
      }
    }
    final parsed = reference;
    final book = books
        .where(
          (b) =>
              b.englishName.toLowerCase() ==
                  (parsed?.bookName ?? '').toLowerCase() ||
              b.swahiliName.toLowerCase() ==
                  (parsed?.bookName ?? '').toLowerCase(),
        )
        .firstOrNull;
    if (parsed == null || parsed.verse == null || book == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a complete reference such as John 3:16.'),
        ),
      );
      return;
    }
    final found = await repo.getVerse(
      versionId: widget.verse.versionId,
      bookId: book.id,
      chapterNumber: parsed.chapter,
      verseNumber: parsed.verse!,
    );
    if (!mounted) return;
    if (found == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Verse not found.')));
      return;
    }
    final s = _source;
    if (s == (book: book.id, chapter: parsed.chapter, verse: parsed.verse!)) {
      return;
    }
    final noteInput = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Explain this link'),
        content: TextField(
          controller: noteInput,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Personal explanation (optional)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, noteInput.text.trim()),
            child: const Text('Save link'),
          ),
        ],
      ),
    );
    noteInput.dispose();
    if (!mounted || note == null) return;
    await ref
        .read(readerToolsStoreProvider)
        .link(
          s.book,
          s.chapter,
          s.verse,
          book.id,
          parsed.chapter,
          parsed.verse!,
          note,
        );
    if (mounted) setState(() => _links = _load());
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.sizeOf(context).height * .7,
      child: Column(
        children: [
          ListTile(
            title: const Text('Cross references'),
            subtitle: Text(
              '${widget.verse.chapterNumber}:${widget.verse.verseNumber}',
            ),
            trailing: IconButton(
              tooltip: 'Link a verse',
              onPressed: _add,
              icon: const Icon(Icons.add_link),
            ),
          ),
          const Divider(),
          Expanded(
            child:
                FutureBuilder<
                  List<({VerseAddress address, bool personal, String note})>
                >(
                  future: _links,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text('${snapshot.error}'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final links = snapshot.data!;
                    if (links.isEmpty) {
                      return const Center(
                        child: Text('No references yet. Add a personal link.'),
                      );
                    }
                    return FutureBuilder(
                      future: ref.read(bibleRepositoryProvider).getBooks(),
                      builder: (context, books) {
                        if (!books.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final names = {
                          for (final b in books.data!) b.id: b.englishName,
                        };
                        return ListView.builder(
                          itemCount: links.length,
                          itemBuilder: (context, i) {
                            final item = links[i];
                            final a = item.address;
                            return ListTile(
                              leading: Icon(
                                item.personal
                                    ? Icons.link
                                    : Icons.auto_stories_outlined,
                              ),
                              title: Text(
                                '${names[a.book] ?? 'Bible'} ${a.chapter}:${a.verse}',
                              ),
                              subtitle: Text(
                                item.personal
                                    ? (item.note.isEmpty
                                          ? 'Personal link'
                                          : item.note)
                                    : (item.note.isEmpty
                                          ? 'Cross reference'
                                          : item.note),
                              ),
                              trailing: item.personal
                                  ? IconButton(
                                      tooltip: 'Remove link',
                                      icon: const Icon(Icons.link_off),
                                      onPressed: () async {
                                        final s = _source;
                                        await ref
                                            .read(readerToolsStoreProvider)
                                            .removeLink(
                                              s.book,
                                              s.chapter,
                                              s.verse,
                                              a.book,
                                              a.chapter,
                                              a.verse,
                                            );
                                        if (mounted) {
                                          setState(() => _links = _load());
                                        }
                                      },
                                    )
                                  : null,
                              onTap: () {
                                final nav = Navigator.of(context);
                                ref
                                    .read(bibleReaderTargetProvider.notifier)
                                    .setTarget(
                                      BibleReaderTarget(
                                        versionId: widget.verse.versionId,
                                        bookId: a.book,
                                        chapterNumber: a.chapter,
                                        verseNumber: a.verse,
                                      ),
                                    );
                                nav.pop();
                              },
                            );
                          },
                        );
                      },
                    );
                  },
                ),
          ),
        ],
      ),
    ),
  );
}

class ReadingHistoryScreen extends ConsumerWidget {
  const ReadingHistoryScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(readingHistoryProvider);
    final books = ref.watch(bibleRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Reading history')),
      body: history.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (rows) => FutureBuilder(
          future: books.getBooks(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final names = {for (final b in snapshot.data!) b.id: b.englishName};
            if (rows.isEmpty) {
              return const Center(
                child: Text('Your reading history will appear here.'),
              );
            }
            return ListView.builder(
              itemCount: rows.length,
              itemBuilder: (context, i) {
                final r = rows[i];
                final date = DateTime.fromMillisecondsSinceEpoch(
                  r['visited_at'] as int,
                );
                return ListTile(
                  leading: const Icon(Icons.history),
                  title: Text(
                    '${names[r['book_id']] ?? 'Bible'} ${r['chapter']}:${r['verse']}',
                  ),
                  subtitle: Text(
                    MaterialLocalizations.of(context).formatMediumDate(date),
                  ),
                  onTap: () => openReaderTarget(
                    context,
                    ref,
                    BibleReaderTarget(
                      versionId: r['version_id'] as int,
                      bookId: r['book_id'] as int,
                      chapterNumber: r['chapter'] as int,
                      verseNumber: r['verse'] as int,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
