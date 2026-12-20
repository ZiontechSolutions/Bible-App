import 'package:flutter/material.dart';

class BibleFactsScreen extends StatelessWidget {
  const BibleFactsScreen({super.key});
  static const _facts = <(String, String, IconData)>[
    (
      '66 books',
      'The Protestant Bible has 39 books in the Old Testament and 27 in the New Testament.',
      Icons.menu_book_rounded,
    ),
    (
      '1,189 chapters',
      'A commonly cited count across the 66-book Protestant Bible.',
      Icons.library_books_outlined,
    ),
    (
      'Longest verse',
      'Esther 8:9 is commonly identified as the longest verse in the King James Version.',
      Icons.format_align_justify_rounded,
    ),
    (
      'Shortest verse',
      '“Jesus wept.” — John 11:35 in the King James Version.',
      Icons.short_text_rounded,
    ),
    (
      'Longest chapter',
      'Psalm 119 has 176 verses and is the longest chapter.',
      Icons.view_day_outlined,
    ),
    (
      'Shortest chapter',
      'Psalm 117 has just two verses and is the shortest chapter.',
      Icons.view_headline_rounded,
    ),
    (
      'A repeated passage',
      'Psalm 14 and Psalm 53 share much of the same wording, with differences between the two.',
      Icons.repeat_rounded,
    ),
    (
      'Parallel history',
      '2 Kings 19 and Isaiah 37 recount substantially parallel events about Jerusalem’s deliverance.',
      Icons.compare_arrows_rounded,
    ),
  ];
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bible Facts')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'A few fascinating details from the Bible. Verse-length facts refer to the King James Version; counts can vary by canon and tradition.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        for (final fact in _facts)
          Card(
            margin: const EdgeInsets.symmetric(vertical: 5),
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: Icon(
                fact.$3,
                size: 28,
                color: Theme.of(context).colorScheme.primary,
              ),
              title: Text(
                fact.$1,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(fact.$2),
              ),
            ),
          ),
      ],
    ),
  );
}
