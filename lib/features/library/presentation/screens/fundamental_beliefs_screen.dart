import 'package:flutter/material.dart';

import '../data/sda_belief_statements.dart';

class FundamentalBeliefsScreen extends StatelessWidget {
  const FundamentalBeliefsScreen({super.key});

  static const _groups = <(String, String)>[
    ('God', '1-5'),
    ('Humanity', '6-7'),
    ('Salvation', '8-11'),
    ('Church', '12-16'),
    ('Daily Living', '17-23'),
    ('Restoration and the New Earth', '24-28'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('28 Fundamental Beliefs')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'The 28 Seventh-day Adventist Fundamental Beliefs, with their full statements and Bible references.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
        for (final group in _groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
            child: Text(
              '${group.$1}  |  ${group.$2}',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          ...List.generate(_rangeCount(group.$2), (i) {
            final number = _start(group.$2) + i;
            final statement = sdaBeliefStatements[number - 1];
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 3),
              child: ExpansionTile(
                leading: CircleAvatar(
                  radius: 16,
                  child: Text('$number', style: const TextStyle(fontSize: 12)),
                ),
                title: Text(statement.$1),
                childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      statement.$2,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(height: 1.5),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ],
    ),
  );

  static int _start(String range) => int.parse(range.split('-').first);

  static int _rangeCount(String range) {
    final parts = range.split('-').map(int.parse).toList();
    return parts.last - parts.first + 1;
  }
}
