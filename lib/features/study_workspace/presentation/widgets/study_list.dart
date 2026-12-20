import 'package:bible_app/core/database/app_database.dart';
import 'package:flutter/material.dart';

/// Displays saved Bible studies and delegates study operations to its parent.
///
/// This widget deliberately does not access the repository directly. The
/// screen/controller remains responsible for persistence and error handling.
class StudyList extends StatelessWidget {
  const StudyList({
    super.key,
    required this.studies,
    required this.onOpen,
    required this.onCreate,
    required this.onRename,
    required this.onDelete,
    this.selectedStudyId,
    this.compact = false,
    this.emptyTitle = 'No studies yet',
    this.emptyMessage = 'Create a study to collect Bible verses, record observations, and save research excerpts.',
  });

  final List<StudyWorkspace> studies;
  final ValueChanged<StudyWorkspace> onOpen;
  final VoidCallback onCreate;
  final ValueChanged<StudyWorkspace> onRename;
  final ValueChanged<StudyWorkspace> onDelete;
  final int? selectedStudyId;
  final bool compact;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (studies.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.menu_book_outlined,
                  size: 52,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Text(
                  emptyTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(emptyMessage, textAlign: TextAlign.center),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(Icons.add),
                  label: const Text('Create your first study'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.all(compact ? 8 : 16),
      children: [
        if (!compact)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Your studies',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                FilledButton.icon(
                  onPressed: onCreate,
                  icon: const Icon(Icons.add),
                  label: const Text('New study'),
                ),
              ],
            ),
          ),
        for (final study in studies)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              selected: study.id == selectedStudyId,
              leading: CircleAvatar(
                backgroundColor: study.id == selectedStudyId
                    ? Theme.of(context).colorScheme.primaryContainer
                    : null,
                child: Icon(
                  Icons.menu_book_outlined,
                  color: study.id == selectedStudyId
                      ? Theme.of(context).colorScheme.onPrimaryContainer
                      : null,
                ),
              ),
              title: Text(
                study.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: study.description?.trim().isNotEmpty == true
                  ? Text(
                      study.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    )
                  : const Text('No description'),
              onTap: () => onOpen(study),
              trailing: PopupMenuButton<String>(
                tooltip: 'Study options',
                onSelected: (value) {
                  switch (value) {
                    case 'open':
                      onOpen(study);
                    case 'rename':
                      onRename(study);
                    case 'delete':
                      onDelete(study);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'open',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.open_in_new),
                      title: Text('Open'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'rename',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Rename'),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.delete_outline),
                      title: Text('Delete'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
