import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/bible_search_query.dart';
import '../../domain/models/bible_search_result.dart';
import '../../domain/services/search_reference_parser.dart';
import '../providers/search_provider.dart';
import '../../../bible/presentation/providers/bible_reader_target.dart';
import '../../../bible/presentation/providers/bible_reader_target_provider.dart';
import '../../../reader_tools/presentation/reader_tools_provider.dart';
import '../../../../core/providers/repository_providers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.onResultSelected});

  final void Function(BibleSearchResult result)? onResultSelected;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await ref
        .read(searchControllerProvider.notifier)
        .searchValue(_controller.text);
  }

  void _openResult(BibleSearchResult result) {
    final callback = widget.onResultSelected;

    if (callback != null) {
      callback(result);
      return;
    }

    final state = ref.read(searchControllerProvider);
    final index = state.results.indexOf(result);
    if (index >= 0) {
      ref
          .read(readerSearchContextProvider.notifier)
          .state = ReaderSearchContext(state.query, [
        for (final r in state.results)
          (
            version: r.versionId,
            book: r.bookId,
            chapter: r.chapterNumber,
            verse: r.verseNumber,
          ),
      ], index);
    }

    ref
        .read(bibleReaderTargetProvider.notifier)
        .setTarget(
          BibleReaderTarget(
            versionId: result.versionId,
            bookId: result.bookId,
            chapterNumber: result.chapterNumber,
            verseNumber: result.verseNumber,
          ),
        );

    context.go('/bible');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(searchControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Search Bible')),
      body: Column(
        children: [
          _SearchInput(
            controller: _controller,
            focusNode: _focusNode,
            onSubmitted: (_) => _submit(),
            onClear: () {
              _controller.clear();
              ref.read(searchControllerProvider.notifier).clear();
              _focusNode.requestFocus();
            },
          ),
          _Filters(
            scope: state.scope,
            translation: state.translation,
            onScopeChanged: (value) {
              ref.read(searchControllerProvider.notifier).setScope(value);
            },
            onTranslationChanged: (value) {
              ref.read(searchControllerProvider.notifier).setTranslation(value);
            },
          ),
          Expanded(
            child: _SearchBody(
              state: state,
              onResultSelected: _openResult,
              onTipSelected: (value) {
                _controller.text = value;
                _controller.selection = TextSelection.collapsed(
                  offset: _controller.text.length,
                );
                _submit();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchInput extends StatelessWidget {
  const _SearchInput({
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: TextInputAction.search,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          hintText: 'Search Scripture or reference',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: IconButton(
            tooltip: 'Clear',
            icon: const Icon(Icons.clear),
            onPressed: onClear,
          ),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.scope,
    required this.translation,
    required this.onScopeChanged,
    required this.onTranslationChanged,
  });

  final BibleSearchScope scope;
  final BibleSearchTranslation translation;
  final ValueChanged<BibleSearchScope> onScopeChanged;
  final ValueChanged<BibleSearchTranslation> onTranslationChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          DropdownButton<BibleSearchScope>(
            value: scope,
            onChanged: (value) {
              if (value != null) {
                onScopeChanged(value);
              }
            },
            items: BibleSearchScope.values
                .map(
                  (value) =>
                      DropdownMenuItem(value: value, child: Text(value.label)),
                )
                .toList(),
          ),
          const SizedBox(width: 16),
          DropdownButton<BibleSearchTranslation>(
            value: translation,
            onChanged: (value) {
              if (value != null) {
                onTranslationChanged(value);
              }
            },
            items: BibleSearchTranslation.values
                .map(
                  (value) =>
                      DropdownMenuItem(value: value, child: Text(value.label)),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _SearchBody extends StatelessWidget {
  const _SearchBody({
    required this.state,
    required this.onResultSelected,
    required this.onTipSelected,
  });

  final SearchState state;
  final void Function(BibleSearchResult result) onResultSelected;
  final ValueChanged<String> onTipSelected;

  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(state.error!, textAlign: TextAlign.center),
        ),
      );
    }

    if (!state.hasSearched) {
      return _SearchTips(onTipSelected: onTipSelected);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
          child: Text(
            '${state.totalHits} results',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        if (state.results.isEmpty)
          const Expanded(
            child: Center(child: Text('No matching Scripture found.')),
          )
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              itemCount: state.results.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final result = state.results[index];

                return _SearchResultTile(
                  result: result,
                  query: state.query,
                  onTap: () => onResultSelected(result),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({
    required this.result,
    required this.query,
    required this.onTap,
  });

  final BibleSearchResult result;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      onTap: onTap,
      title: Row(
        children: [
          Expanded(
            child: Text(
              result.reference,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Text(
            result.translationLabel,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: _HighlightedSearchText(text: result.text, query: query),
      ),
    );
  }
}

/// Highlights whole search tokens, or the complete sequence for quoted phrases.
class _HighlightedSearchText extends StatelessWidget {
  const _HighlightedSearchText({required this.text, required this.query});

  final String text;
  final String query;

  static final _words = RegExp(r'[\p{L}\p{M}\p{N}]+', unicode: true);
  static final _references = SearchReferenceParser();

  @override
  Widget build(BuildContext context) {
    final value = query.trim();
    if (value.isEmpty ||
        _references.parse(value) != null ||
        _references.parseBookOnly(value) != null) {
      return Text(text);
    }
    final phrase =
        value.length >= 2 && value.startsWith('"') && value.endsWith('"');
    final terms = _words
        .allMatches(value)
        .map((m) => m.group(0)!.toLowerCase())
        .toList();
    if (terms.isEmpty) return Text(text);

    final tokens = _words.allMatches(text).toList();
    final ranges = <(int, int)>[];
    if (phrase) {
      for (var i = 0; i + terms.length <= tokens.length; i++) {
        var matches = true;
        for (var j = 0; j < terms.length; j++) {
          if (tokens[i + j].group(0)!.toLowerCase() != terms[j]) {
            matches = false;
            break;
          }
        }
        if (matches) {
          ranges.add((tokens[i].start, tokens[i + terms.length - 1].end));
          i += terms.length - 1;
        }
      }
    } else {
      final termSet = terms.toSet();
      for (final token in tokens) {
        if (termSet.contains(token.group(0)!.toLowerCase())) {
          ranges.add((token.start, token.end));
        }
      }
    }
    if (ranges.isEmpty) return Text(text);

    final colors = Theme.of(context).colorScheme;
    final matchStyle = TextStyle(
      backgroundColor: colors.tertiaryContainer,
      color: colors.onTertiaryContainer,
      fontWeight: FontWeight.w700,
    );
    final spans = <TextSpan>[];
    var offset = 0;
    for (final (start, end) in ranges) {
      if (start > offset) {
        spans.add(TextSpan(text: text.substring(offset, start)));
      }
      spans.add(TextSpan(text: text.substring(start, end), style: matchStyle));
      offset = end;
    }
    if (offset < text.length) spans.add(TextSpan(text: text.substring(offset)));
    return Text.rich(TextSpan(children: spans));
  }
}

class _SearchTips extends ConsumerWidget {
  const _SearchTips({required this.onTipSelected});

  final ValueChanged<String> onTipSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tips = <String>[
      'faith',
      'love God',
      '"fear not"',
      'John 3:16',
      'Psalm 23',
      'Romans',
    ];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        ...ref
            .watch(recentSearchesProvider)
            .when(
              data: (entries) => [
                if (entries.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recent searches',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(searchHistoryRepositoryProvider)
                            .clearHistory(),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final query in entries.map((e) => e.query).toSet())
                        ActionChip(
                          label: Text(query),
                          onPressed: () => onTipSelected(query),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ],
              loading: () => <Widget>[],
              error: (_, _) => <Widget>[],
            ),
        Text('Search Tips', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        const Text(
          'Search for a word, several words, a phrase, a book, '
          'chapter or verse reference.',
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: tips
              .map(
                (tip) => ActionChip(
                  label: Text(tip),
                  onPressed: () => onTipSelected(tip),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
