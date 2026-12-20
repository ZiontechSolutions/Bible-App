import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/study_workspace_providers.dart';

/// CRUD interface for observations associated with a study.
class StudyWorkspaceObservationsTab extends ConsumerWidget {
  const StudyWorkspaceObservationsTab({required this.studyId, super.key});

  final int studyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final observationsAsync = ref.watch(
      studyWorkspaceObservationsProvider(studyId),
    );

    return observationsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _TabError(
        message: 'Could not load observations.',
        error: error,
        onRetry: () =>
            ref.invalidate(studyWorkspaceObservationsProvider(studyId)),
      ),
      data: (observations) {
        return Column(
          children: [
            Expanded(
              child: observations.isEmpty
                  ? const _TabEmptyState(
                      icon: Icons.lightbulb_outline,
                      title: 'No observations yet',
                      message:
                          'Record insights, questions, interpretations, '
                          'and personal reflections for this study.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: observations.length,
                      separatorBuilder: (_, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final observation = observations[index];

                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.fromLTRB(
                              16,
                              8,
                              4,
                              8,
                            ),
                            leading: const CircleAvatar(
                              child: Icon(Icons.lightbulb_outline),
                            ),
                            title: Text(
                              observation.title.trim().isEmpty
                                  ? 'Observation'
                                  : observation.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    observation.content,
                                    maxLines: 5,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (observation.reference
                                          ?.trim()
                                          .isNotEmpty ==
                                      true) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      observation.reference!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            isThreeLine: true,
                            trailing: PopupMenuButton<String>(
                              tooltip: 'Observation options',
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  await _editObservation(
                                    context,
                                    ref,
                                    studyId,
                                    observation,
                                  );
                                } else if (value == 'delete') {
                                  await _deleteObservation(
                                    context,
                                    ref,
                                    studyId,
                                    observation,
                                  );
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(Icons.edit_outlined),
                                    title: Text('Edit'),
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
                            onTap: () => _editObservation(
                              context,
                              ref,
                              studyId,
                              observation,
                            ),
                          ),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _createObservation(context, ref, studyId),
                    icon: const Icon(Icons.add),
                    label: const Text('Add observation'),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// CRUD interface for research excerpts associated with a study.
class StudyWorkspaceResearchTab extends ConsumerWidget {
  const StudyWorkspaceResearchTab({required this.studyId, super.key});

  final int studyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final researchAsync = ref.watch(studyWorkspaceResearchProvider(studyId));

    return researchAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _TabError(
        message: 'Could not load research excerpts.',
        error: error,
        onRetry: () => ref.invalidate(studyWorkspaceResearchProvider(studyId)),
      ),
      data: (excerpts) {
        return Column(
          children: [
            Expanded(
              child: excerpts.isEmpty
                  ? const _TabEmptyState(
                      icon: Icons.library_books_outlined,
                      title: 'No research saved',
                      message:
                          'Save quotations, commentary excerpts, and other '
                          'research with their source details.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: excerpts.length,
                      separatorBuilder: (_, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final excerpt = excerpts[index];

                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            contentPadding: const EdgeInsets.fromLTRB(
                              16,
                              8,
                              4,
                              8,
                            ),
                            leading: const CircleAvatar(
                              child: Icon(Icons.library_books_outlined),
                            ),
                            title: Text(
                              excerpt.title.trim().isEmpty
                                  ? excerpt.sourceTitle
                                  : excerpt.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    excerpt.excerpt,
                                    maxLines: 5,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    excerpt.sourceTitle,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge,
                                  ),
                                  if (excerpt.author?.trim().isNotEmpty == true)
                                    Text('Author: ${excerpt.author}'),
                                  if (excerpt.sourceReference
                                          ?.trim()
                                          .isNotEmpty ==
                                      true)
                                    Text(
                                      'Source reference: '
                                      '${excerpt.sourceReference}',
                                    ),
                                  if (excerpt.bibleReference
                                          ?.trim()
                                          .isNotEmpty ==
                                      true)
                                    Text(
                                      'Bible reference: '
                                      '${excerpt.bibleReference}',
                                    ),
                                ],
                              ),
                            ),
                            isThreeLine: true,
                            trailing: PopupMenuButton<String>(
                              tooltip: 'Research options',
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  await _editResearch(
                                    context,
                                    ref,
                                    studyId,
                                    excerpt,
                                  );
                                } else if (value == 'delete') {
                                  await _deleteResearch(
                                    context,
                                    ref,
                                    studyId,
                                    excerpt,
                                  );
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(Icons.edit_outlined),
                                    title: Text('Edit'),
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
                            onTap: () =>
                                _editResearch(context, ref, studyId, excerpt),
                          ),
                        );
                      },
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _createResearch(context, ref, studyId),
                    icon: const Icon(Icons.add),
                    label: const Text('Add research excerpt'),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Observation CRUD
// -----------------------------------------------------------------------------

Future<void> _createObservation(
  BuildContext context,
  WidgetRef ref,
  int studyId,
) async {
  final input = await _showObservationDialog(context);

  if (input == null || !context.mounted) return;

  try {
    await ref
        .read(studyWorkspaceRepositoryProvider)
        .addStudyObservation(
          studyId: studyId,
          title: input.title,
          content: input.content,
          reference: input.reference,
        );

    ref.invalidate(studyWorkspaceObservationsProvider(studyId));

    if (context.mounted) {
      _showTabMessage(context, 'Observation added.');
    }
  } catch (error) {
    if (context.mounted) {
      _showTabMessage(context, 'Could not add observation: $error');
    }
  }
}

Future<void> _editObservation(
  BuildContext context,
  WidgetRef ref,
  int studyId,
  dynamic observation,
) async {
  final input = await _showObservationDialog(
    context,
    title: observation.title as String,
    content: observation.content as String,
    reference: observation.reference as String?,
  );

  if (input == null || !context.mounted) return;

  try {
    final updated = await ref
        .read(studyWorkspaceRepositoryProvider)
        .updateStudyObservation(
          observationId: observation.id as int,
          title: input.title,
          content: input.content,
          reference: input.reference,
        );

    ref.invalidate(studyWorkspaceObservationsProvider(studyId));

    if (context.mounted) {
      _showTabMessage(
        context,
        updated ? 'Observation updated.' : 'Observation not found.',
      );
    }
  } catch (error) {
    if (context.mounted) {
      _showTabMessage(context, 'Could not update observation: $error');
    }
  }
}

Future<void> _deleteObservation(
  BuildContext context,
  WidgetRef ref,
  int studyId,
  dynamic observation,
) async {
  final confirmed = await _confirmDelete(
    context,
    title: 'Delete observation?',
    message: 'This observation will be permanently deleted.',
  );

  if (!confirmed || !context.mounted) return;

  try {
    await ref
        .read(studyWorkspaceRepositoryProvider)
        .deleteStudyObservation(observation.id as int);

    ref.invalidate(studyWorkspaceObservationsProvider(studyId));

    if (context.mounted) {
      _showTabMessage(context, 'Observation deleted.');
    }
  } catch (error) {
    if (context.mounted) {
      _showTabMessage(context, 'Could not delete observation: $error');
    }
  }
}

// -----------------------------------------------------------------------------
// Research CRUD
// -----------------------------------------------------------------------------

Future<void> _createResearch(
  BuildContext context,
  WidgetRef ref,
  int studyId,
) async {
  final input = await _showResearchDialog(context);

  if (input == null || !context.mounted) return;

  try {
    await ref
        .read(studyWorkspaceRepositoryProvider)
        .addStudyResearchExcerpt(
          studyId: studyId,
          title: input.title,
          excerpt: input.excerpt,
          sourceTitle: input.sourceTitle,
          sourceReference: input.sourceReference,
          author: input.author,
          bibleReference: input.bibleReference,
        );

    ref.invalidate(studyWorkspaceResearchProvider(studyId));

    if (context.mounted) {
      _showTabMessage(context, 'Research excerpt added.');
    }
  } catch (error) {
    if (context.mounted) {
      _showTabMessage(context, 'Could not add research excerpt: $error');
    }
  }
}

Future<void> _editResearch(
  BuildContext context,
  WidgetRef ref,
  int studyId,
  dynamic excerpt,
) async {
  final input = await _showResearchDialog(
    context,
    title: excerpt.title as String,
    excerpt: excerpt.excerpt as String,
    sourceTitle: excerpt.sourceTitle as String,
    sourceReference: excerpt.sourceReference as String?,
    author: excerpt.author as String?,
    bibleReference: excerpt.bibleReference as String?,
  );

  if (input == null || !context.mounted) return;

  try {
    final updated = await ref
        .read(studyWorkspaceRepositoryProvider)
        .updateStudyResearchExcerpt(
          excerptId: excerpt.id as int,
          title: input.title,
          excerpt: input.excerpt,
          sourceTitle: input.sourceTitle,
          sourceReference: input.sourceReference,
          author: input.author,
          bibleReference: input.bibleReference,
        );

    ref.invalidate(studyWorkspaceResearchProvider(studyId));

    if (context.mounted) {
      _showTabMessage(
        context,
        updated ? 'Research excerpt updated.' : 'Research excerpt not found.',
      );
    }
  } catch (error) {
    if (context.mounted) {
      _showTabMessage(context, 'Could not update research excerpt: $error');
    }
  }
}

Future<void> _deleteResearch(
  BuildContext context,
  WidgetRef ref,
  int studyId,
  dynamic excerpt,
) async {
  final confirmed = await _confirmDelete(
    context,
    title: 'Delete research excerpt?',
    message: 'This research excerpt will be permanently deleted.',
  );

  if (!confirmed || !context.mounted) return;

  try {
    await ref
        .read(studyWorkspaceRepositoryProvider)
        .deleteStudyResearchExcerpt(excerpt.id as int);

    ref.invalidate(studyWorkspaceResearchProvider(studyId));

    if (context.mounted) {
      _showTabMessage(context, 'Research excerpt deleted.');
    }
  } catch (error) {
    if (context.mounted) {
      _showTabMessage(context, 'Could not delete research excerpt: $error');
    }
  }
}

// -----------------------------------------------------------------------------
// Dialogs and common helpers
// -----------------------------------------------------------------------------

class _ObservationInput {
  const _ObservationInput({
    required this.title,
    required this.content,
    required this.reference,
  });

  final String title;
  final String content;
  final String? reference;
}

Future<_ObservationInput?> _showObservationDialog(
  BuildContext context, {
  String title = '',
  String content = '',
  String? reference,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController(text: title);
  final contentController = TextEditingController(text: content);
  final referenceController = TextEditingController(text: reference ?? '');

  try {
    return await showDialog<_ObservationInput>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title.isEmpty ? 'Add observation' : 'Edit observation'),
        content: SizedBox(
          width: 480,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    maxLength: 200,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Title (optional)',
                      hintText: 'e.g. The importance of faith',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contentController,
                    autofocus: true,
                    minLines: 4,
                    maxLines: 8,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Observation',
                      hintText: 'Write your insight or question...',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter an observation.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: referenceController,
                    decoration: const InputDecoration(
                      labelText: 'Reference (optional)',
                      hintText: 'e.g. John 15:5',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;

              Navigator.pop(
                dialogContext,
                _ObservationInput(
                  title: titleController.text.trim(),
                  content: contentController.text.trim(),
                  reference: _nullableText(referenceController.text),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  } finally {
    titleController.dispose();
    contentController.dispose();
    referenceController.dispose();
  }
}

class _ResearchInput {
  const _ResearchInput({
    required this.title,
    required this.excerpt,
    required this.sourceTitle,
    required this.sourceReference,
    required this.author,
    required this.bibleReference,
  });

  final String title;
  final String excerpt;
  final String sourceTitle;
  final String? sourceReference;
  final String? author;
  final String? bibleReference;
}

Future<_ResearchInput?> _showResearchDialog(
  BuildContext context, {
  String title = '',
  String excerpt = '',
  String sourceTitle = '',
  String? sourceReference,
  String? author,
  String? bibleReference,
}) async {
  final formKey = GlobalKey<FormState>();
  final titleController = TextEditingController(text: title);
  final excerptController = TextEditingController(text: excerpt);
  final sourceTitleController = TextEditingController(text: sourceTitle);
  final sourceReferenceController = TextEditingController(
    text: sourceReference ?? '',
  );
  final authorController = TextEditingController(text: author ?? '');
  final bibleReferenceController = TextEditingController(
    text: bibleReference ?? '',
  );

  try {
    return await showDialog<_ResearchInput>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          title.isEmpty ? 'Add research excerpt' : 'Edit research excerpt',
        ),
        content: SizedBox(
          width: 520,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    maxLength: 200,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Entry title (optional)',
                      hintText: 'e.g. Notes on the parable',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: excerptController,
                    autofocus: true,
                    minLines: 4,
                    maxLines: 8,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Excerpt or research notes',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter the excerpt or research notes.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: sourceTitleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Source title',
                      hintText: 'e.g. Bible commentary title',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Enter the source title.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: authorController,
                    decoration: const InputDecoration(
                      labelText: 'Author (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: sourceReferenceController,
                    decoration: const InputDecoration(
                      labelText: 'Source reference (optional)',
                      hintText: 'e.g. page 42 or chapter 3',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bibleReferenceController,
                    decoration: const InputDecoration(
                      labelText: 'Bible reference (optional)',
                      hintText: 'e.g. Romans 8:28',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;

              Navigator.pop(
                dialogContext,
                _ResearchInput(
                  title: titleController.text.trim(),
                  excerpt: excerptController.text.trim(),
                  sourceTitle: sourceTitleController.text.trim(),
                  sourceReference: _nullableText(
                    sourceReferenceController.text,
                  ),
                  author: _nullableText(authorController.text),
                  bibleReference: _nullableText(bibleReferenceController.text),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  } finally {
    titleController.dispose();
    excerptController.dispose();
    sourceTitleController.dispose();
    sourceReferenceController.dispose();
    authorController.dispose();
    bibleReferenceController.dispose();
  }
}

Future<bool> _confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  return result == true;
}

String? _nullableText(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

void _showTabMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class _TabError extends StatelessWidget {
  const _TabError({
    required this.message,
    required this.error,
    required this.onRetry,
  });

  final String message;
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 40),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabEmptyState extends StatelessWidget {
  const _TabEmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
