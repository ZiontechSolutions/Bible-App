import 'package:flutter/material.dart';

class ParallelScriptureLayout extends StatelessWidget {
  const ParallelScriptureLayout({
    super.key,
    required this.kjv,
    required this.swahili,
  });

  final Widget kjv;
  final Widget swahili;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (width >= 900) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _Panel(title: 'KJV', child: kjv),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _Panel(title: 'Swahili', child: swahili),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(title: 'KJV', child: kjv),
        const SizedBox(height: 20),
        _Panel(title: 'Swahili', child: swahili),
      ],
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              title,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
