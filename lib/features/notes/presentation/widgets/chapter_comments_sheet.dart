import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';

class ChapterCommentsSheet extends ConsumerStatefulWidget {
  const ChapterCommentsSheet({
    required this.versionId,
    required this.bookId,
    required this.chapterId,
    required this.bookName,
    required this.chapterNumber,
    super.key,
  });

  final int versionId;
  final int bookId;
  final int chapterId;
  final String bookName;
  final int chapterNumber;

  @override
  ConsumerState<ChapterCommentsSheet> createState() =>
      _ChapterCommentsSheetState();
}

class _ChapterCommentsSheetState extends ConsumerState<ChapterCommentsSheet> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(notesRepositoryProvider);
    final reference = '${widget.bookName} ${widget.chapterNumber}';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chapter notes',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        reference,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: StreamBuilder<List<dynamic>>(
                stream: repository.watchChapterComments(
                  versionId: widget.versionId,
                  bookId: widget.bookId,
                  chapterNumber: widget.chapterNumber,
                ),
                builder: (context, snapshot) {
                  final comments = snapshot.data ?? const <dynamic>[];
                  if (comments.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Text(
                          'No chapter notes yet. Add a thought below.',
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: comments.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final comment = comments[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(comment.content),
                        subtitle: Text(_date(comment.createdAt)),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Comment options',
                          onSelected: (action) async {
                            if (action == 'edit') {
                              final controller = TextEditingController(
                                text: comment.content.toString(),
                              );
                              final edited = await showDialog<String>(
                                context: context,
                                builder: (dialogContext) => AlertDialog(
                                  title: const Text('Edit chapter note'),
                                  content: TextField(
                                    controller: controller,
                                    minLines: 3,
                                    maxLines: 7,
                                    autofocus: true,
                                    decoration: const InputDecoration(
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(dialogContext),
                                      child: const Text('Cancel'),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(
                                        dialogContext,
                                        controller.text.trim(),
                                      ),
                                      child: const Text('Save'),
                                    ),
                                  ],
                                ),
                              );
                              controller.dispose();
                              if (edited != null && edited.isNotEmpty) {
                                await repository.updateChapterComment(
                                  id: comment.id,
                                  content: edited,
                                );
                              }
                            }
                            if (action == 'delete') {
                              await repository.deleteChapterComment(comment.id);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: 'Add a chapter comment',
                hintText: 'Record a summary, question, or reflection',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: 'Save comment',
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final content = _controller.text.trim();
    if (content.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(notesRepositoryProvider)
          .addChapterComment(
            versionId: widget.versionId,
            bookId: widget.bookId,
            chapterId: widget.chapterId,
            chapterNumber: widget.chapterNumber,
            content: content,
          );
      _controller.clear();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
