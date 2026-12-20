import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Your Bible study items',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          _SavedCard(
            icon: Icons.bookmark,
            title: 'Bookmarks',
            subtitle: 'Saved reading locations',
            onTap: () => context.go('/saved/bookmarks'),
          ),
          _SavedCard(
            icon: Icons.favorite,
            title: 'Favorites',
            subtitle: 'Scripture marked as favorite',
            onTap: () => context.go('/saved/favorites'),
          ),
          _SavedCard(
            icon: Icons.highlight,
            title: 'Highlights',
            subtitle: 'Highlighted Scripture passages',
            onTap: () => context.go('/saved/highlights'),
          ),
          _SavedCard(
            icon: Icons.note_alt_outlined,
            title: 'Notes',
            subtitle: 'Personal study notes',
            onTap: () => context.go('/saved/notes'),
          ),
          _SavedCard(
            icon: Icons.comment_outlined,
            title: 'Comments',
            subtitle: 'Verse and chapter comments',
            onTap: () => context.go('/saved/comments'),
          ),
          const SizedBox(height: 12),
          Card(
            color: colorScheme.surfaceContainerHighest,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Access your bookmarks, favorites, highlights, '
                'personal notes, and comments from one place.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
