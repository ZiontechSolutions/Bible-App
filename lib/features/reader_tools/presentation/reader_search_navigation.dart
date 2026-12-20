import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bible/presentation/providers/bible_reader_target.dart';
import '../../bible/presentation/providers/bible_reader_target_provider.dart';
import '../../search/domain/services/search_reference_parser.dart';
import 'reader_tools_provider.dart';

List<(int, int)> readerSearchRanges(String text, String query) {
  final value = query.trim();
  final parser = SearchReferenceParser();
  if (value.isEmpty ||
      parser.parse(value) != null ||
      parser.parseBookOnly(value) != null) {
    return [];
  }
  final words = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);
  final terms = words
      .allMatches(value)
      .map((m) => m.group(0)!.toLowerCase())
      .toList();
  if (terms.isEmpty) return [];
  final tokens = words.allMatches(text).toList();
  if (value.startsWith('"') && value.endsWith('"')) {
    final ranges = <(int, int)>[];
    for (var i = 0; i + terms.length <= tokens.length; i++) {
      var match = true;
      for (var j = 0; j < terms.length; j++) {
        if (tokens[i + j].group(0)!.toLowerCase() != terms[j]) {
          match = false;
          break;
        }
      }
      if (match) {
        ranges.add((tokens[i].start, tokens[i + terms.length - 1].end));
        i += terms.length - 1;
      }
    }
    return ranges;
  }
  final set = terms.toSet();
  return [
    for (final t in tokens)
      if (set.contains(t.group(0)!.toLowerCase())) (t.start, t.end),
  ];
}

class ReaderSearchNavigation extends ConsumerWidget {
  const ReaderSearchNavigation({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(readerSearchContextProvider);
    if (search == null || search.matches.isEmpty) {
      return const SizedBox.shrink();
    }
    void move(int index) {
      if (index < 0 || index >= search.matches.length) return;
      final address = search.matches[index];
      // Each result retains its translation.
      ref.read(readerSearchContextProvider.notifier).state =
          ReaderSearchContext(search.query, search.matches, index);
      ref
          .read(bibleReaderTargetProvider.notifier)
          .setTarget(
            BibleReaderTarget(
              versionId: address.version,
              bookId: address.book,
              chapterNumber: address.chapter,
              verseNumber: address.verse,
            ),
          );
    }

    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(
                '“${search.query}” · ${search.index + 1}/${search.matches.length}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Previous match',
            onPressed: search.index > 0 ? () => move(search.index - 1) : null,
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            tooltip: 'Next match',
            onPressed: search.index + 1 < search.matches.length
                ? () => move(search.index + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
          IconButton(
            tooltip: 'Close search navigation',
            onPressed: () =>
                ref.read(readerSearchContextProvider.notifier).state = null,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

class ReadingRulerOverlay extends StatelessWidget {
  const ReadingRulerOverlay({super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, size) {
        final center = size.maxHeight * .42;
        if (size.maxHeight < 48) return const SizedBox.shrink();
        final shade = Theme.of(context).colorScheme.scrim
            .withValues(alpha: .12);
        return Stack(
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: center - 20,
              child: ColoredBox(color: shade),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: center + 20,
              bottom: 0,
              child: ColoredBox(color: shade),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: center + 19,
              height: 1,
              child: ColoredBox(
                color: Theme.of(context).colorScheme.primary
                    .withValues(alpha: .55),
              ),
            ),
          ],
        );
      },
    ),
  );
}
