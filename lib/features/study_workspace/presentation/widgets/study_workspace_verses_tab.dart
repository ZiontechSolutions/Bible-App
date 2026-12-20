import 'package:bible_app/features/study_workspace/presentation/providers/study_workspace_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StudyWorkspaceVersesTab extends ConsumerWidget {
  const StudyWorkspaceVersesTab({required this.studyId, super.key});

  final int studyId;

  Future<void> _editAnnotation(
    BuildContext context,
    WidgetRef ref, {
    required int verseId,
    required String? currentAnnotation,
  }) async {
    final controller = TextEditingController(text: currentAnnotation ?? '');

    final formKey = GlobalKey<FormState>();

    final annotation = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Verse annotation'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: TextFormField(
                controller: controller,
                autofocus: true,
                maxLines: 6,
                minLines: 3,
                maxLength: 5000,
                decoration: const InputDecoration(
                  labelText: 'Your annotation',
                  hintText:
                      'Record observations, questions, or personal insights.',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(dialogContext).pop(controller.text);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (annotation == null || !context.mounted) {
      return;
    }

    try {
      await ref
          .read(studyWorkspaceRepositoryProvider)
          .updateStudyVerseAnnotation(
            verseId: verseId,
            annotation: annotation.trim().isEmpty ? null : annotation.trim(),
          );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Annotation saved.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save annotation: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _removeVerse(
    BuildContext context,
    WidgetRef ref, {
    required int verseId,
    required String reference,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Remove collected verse?'),
          content: Text(
            'Remove $reference from this study? '
            'This will not delete the verse from the Bible database.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await ref
          .read(studyWorkspaceRepositoryProvider)
          .removeStudyVerse(verseId);

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Verse removed from the study.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not remove verse: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versesAsync = ref.watch(studyWorkspaceVersesProvider(studyId));

    return versesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 40),
              const SizedBox(height: 12),
              const Text(
                'Could not load collected verses.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '$error',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  ref.invalidate(studyWorkspaceVersesProvider(studyId));
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (verses) {
        if (verses.isEmpty) {
          return const _EmptyCollectedVerses();
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          itemCount: verses.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final verse = verses[index];

            final reference =
                '${verse.bookName} ${verse.chapterNumber}:'
                '${verse.verseNumber}';

            final hasAnnotation = verse.annotation?.trim().isNotEmpty ?? false;

            return Card(
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reference,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                verse.translationName,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<_VerseAction>(
                          tooltip: 'Verse actions',
                          onSelected: (action) {
                            switch (action) {
                              case _VerseAction.editAnnotation:
                                _editAnnotation(
                                  context,
                                  ref,
                                  verseId: verse.id,
                                  currentAnnotation: verse.annotation,
                                );
                              case _VerseAction.remove:
                                _removeVerse(
                                  context,
                                  ref,
                                  verseId: verse.id,
                                  reference: reference,
                                );
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: _VerseAction.editAnnotation,
                              child: ListTile(
                                leading: Icon(Icons.edit_note),
                                title: Text('Edit annotation'),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                            PopupMenuItem(
                              value: _VerseAction.remove,
                              child: ListTile(
                                leading: Icon(Icons.delete_outline),
                                title: Text('Remove verse'),
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SelectableText(
                      verse.verseText,
                      style: Theme.of(context).textTheme.bodyLarge
                          ?.copyWith(height: 1.6),
                    ),
                    const SizedBox(height: 12),
                    if (hasAnnotation) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.edit_note,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'My annotation',
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            SelectableText(
                              verse.annotation!,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(height: 1.5),
                            ),
                          ],
                        ),
                      ),
                    ] else
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => _editAnnotation(
                            context,
                            ref,
                            verseId: verse.id,
                            currentAnnotation: verse.annotation,
                          ),
                          icon: const Icon(Icons.add_comment_outlined),
                          label: const Text('Add annotation'),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

enum _VerseAction { editAnnotation, remove }

class _EmptyCollectedVerses extends StatelessWidget {
  const _EmptyCollectedVerses();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 48,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No verses collected yet',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Collect a verse from the Bible reader to keep it '
              'in this study. Your collected verses and annotations '
              'are stored locally.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
