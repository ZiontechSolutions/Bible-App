import 'package:flutter/material.dart';

class HighlightColorSheet extends StatelessWidget {
  const HighlightColorSheet({super.key});

  static const colors = <String, Color>{
    'yellow': Color(0xFFFFEB3B),
    'green': Color(0xFF81C784),
    'blue': Color(0xFF64B5F6),
    'pink': Color(0xFFF48FB1),
    'orange': Color(0xFFFFB74D),
    'purple': Color(0xFFBA68C8),
  };

  static const labels = <String, String>{
    'yellow': 'Yellow',
    'green': 'Green',
    'blue': 'Blue',
    'pink': 'Pink',
    'orange': 'Orange',
    'purple': 'Purple',
  };

  static Future<String?> show(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        return const HighlightColorSheet();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Highlight color',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Choose a color for the selected Scripture.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: colors.entries.map((entry) {
              return _HighlightColorButton(
                name: entry.key,
                label: labels[entry.key]!,
                color: entry.value,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _HighlightColorButton extends StatelessWidget {
  const _HighlightColorButton({
    required this.name,
    required this.label,
    required this.color,
  });

  final String name;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Navigator.of(context).pop(name);
      },
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.55),
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
              ),
              child: const Icon(Icons.highlight, size: 24),
            ),
            const SizedBox(height: 6),
            Text(label),
          ],
        ),
      ),
    );
  }
}
