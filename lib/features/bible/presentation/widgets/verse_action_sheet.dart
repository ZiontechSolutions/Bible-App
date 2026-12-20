import 'package:flutter/material.dart';

import '../../domain/models/bible_verse.dart';

enum BibleVerseAction {
  copy,
  bookmark,
  favorite,
  highlight,
  comment,
  note,
  share,
  narrate,
}

class VerseActionSheet extends StatelessWidget {
  const VerseActionSheet({
    super.key,
    required this.verse,
    required this.onAction,
    this.isBookmarked = false,
    this.isFavorite = false,
  });

  final BibleVerse verse;
  final ValueChanged<BibleVerseAction> onAction;

  /// Whether this verse is currently bookmarked.
  final bool isBookmarked;

  /// Whether this verse is currently marked as a favorite.
  final bool isFavorite;

  static Future<void> show({
    required BuildContext context,
    required BibleVerse verse,
    required ValueChanged<BibleVerseAction> onAction,
    bool isBookmarked = false,
    bool isFavorite = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) {
        return VerseActionSheet(
          verse: verse,
          isBookmarked: isBookmarked,
          isFavorite: isFavorite,
          onAction: (action) {
            Navigator.of(context).pop();
            onAction(action);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final reference = '${verse.chapterNumber}:${verse.verseNumber}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reference,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            verse.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionButton(
                icon: Icons.copy_outlined,
                label: 'Copy',
                onPressed: () {
                  onAction(BibleVerseAction.copy);
                },
              ),

              _ActionButton(
                icon: isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                label: isBookmarked ? 'Remove Bookmark' : 'Bookmark',
                onPressed: () {
                  onAction(BibleVerseAction.bookmark);
                },
              ),

              _ActionButton(
                icon: isFavorite ? Icons.star : Icons.star_border,
                label: isFavorite ? 'Remove Favorite' : 'Favorite',
                onPressed: () {
                  onAction(BibleVerseAction.favorite);
                },
              ),

              _ActionButton(
                icon: Icons.highlight_outlined,
                label: 'Highlight',
                onPressed: () {
                  onAction(BibleVerseAction.highlight);
                },
              ),

              _ActionButton(
                icon: Icons.comment_outlined,
                label: 'Comment',
                onPressed: () {
                  onAction(BibleVerseAction.comment);
                },
              ),

              _ActionButton(
                icon: Icons.note_add_outlined,
                label: 'Note',
                onPressed: () {
                  onAction(BibleVerseAction.note);
                },
              ),

              _ActionButton(
                icon: Icons.share_outlined,
                label: 'Share',
                onPressed: () {
                  onAction(BibleVerseAction.share);
                },
              ),

              _ActionButton(
                icon: Icons.volume_up_outlined,
                label: 'Narrate',
                onPressed: () {
                  onAction(BibleVerseAction.narrate);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    );
  }
}
