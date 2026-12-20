import 'package:flutter/material.dart';

class BibleReaderNavigation extends StatelessWidget {
  const BibleReaderNavigation({
    super.key,
    required this.bookName,
    required this.chapterNumber,
    required this.onBookTap,
    required this.onChapterTap,
    required this.onVerseTap,
    required this.onPrevious,
    required this.onNext,
    required this.hasPrevious,
    required this.hasNext,
    required this.onDisplayModeTap,
    required this.displayModeLabel,
  });

  final String bookName;
  final int chapterNumber;
  final VoidCallback onBookTap;
  final VoidCallback onChapterTap;
  final VoidCallback onVerseTap;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final bool hasPrevious;
  final bool hasNext;
  final VoidCallback onDisplayModeTap;
  final String displayModeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Previous chapter',
                onPressed: hasPrevious ? onPrevious : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: _ReferenceSelector(
                  bookName: bookName,
                  chapterNumber: chapterNumber,
                  onBookTap: onBookTap,
                  onChapterTap: onChapterTap,
                  onVerseTap: onVerseTap,
                ),
              ),
              IconButton(
                tooltip: 'Next chapter',
                onPressed: hasNext ? onNext : null,
                icon: const Icon(Icons.chevron_right),
              ),
              const SizedBox(width: 4),
              _DisplayModeButton(
                label: displayModeLabel,
                onTap: onDisplayModeTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferenceSelector extends StatelessWidget {
  const _ReferenceSelector({
    required this.bookName,
    required this.chapterNumber,
    required this.onBookTap,
    required this.onChapterTap,
    required this.onVerseTap,
  });

  final String bookName;
  final int chapterNumber;
  final VoidCallback onBookTap;
  final VoidCallback onChapterTap;
  final VoidCallback onVerseTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: _SelectorButton(label: bookName, onTap: onBookTap),
          ),
          Container(width: 1, height: 24, color: theme.dividerColor),
          Expanded(
            child: _SelectorButton(
              label: '$chapterNumber',
              onTap: onChapterTap,
            ),
          ),
          Container(width: 1, height: 24, color: theme.dividerColor),
          Expanded(
            child: _SelectorButton(label: 'Verse', onTap: onVerseTap),
          ),
        ],
      ),
    );
  }
}

class _SelectorButton extends StatelessWidget {
  const _SelectorButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _DisplayModeButton extends StatelessWidget {
  const _DisplayModeButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label),
    );
  }
}
