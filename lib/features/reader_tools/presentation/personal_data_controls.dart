import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../study_workspace/presentation/providers/study_workspace_providers.dart';
import 'reader_tools_provider.dart';

const _documents = MethodChannel('bible_app/documents');

void _message(BuildContext context, String text) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

class BackupControls extends ConsumerWidget {
  const BackupControls({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> save() async {
      try {
        final json = await ref.read(readerToolsStoreProvider).exportJson();
        final saved = await _documents.invokeMethod<bool>('save', {
          'text': json,
        });
        if (saved == true && context.mounted) {
          _message(context, 'Backup saved.');
        }
      } on MissingPluginException {
        if (!context.mounted) return;
        final json = await ref.read(readerToolsStoreProvider).exportJson();
        await Clipboard.setData(ClipboardData(text: json));
        if (context.mounted) _message(context, 'Backup copied to clipboard.');
      } catch (e) {
        if (context.mounted) _message(context, 'Backup failed: $e');
      }
    }

    Future<void> restore() async {
      try {
        String? json;
        try {
          json = await _documents.invokeMethod<String>('open');
        } on MissingPluginException {
          if (!context.mounted) return;
          final input = TextEditingController();
          json = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Paste backup JSON'),
              content: TextField(controller: input, maxLines: 6),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, input.text),
                  child: const Text('Continue'),
                ),
              ],
            ),
          );
          input.dispose();
        }
        if (!context.mounted || json == null) return;
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Restore backup?'),
            content: const Text(
              'This replaces the current notes, studies, settings and other saved data.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Replace and restore'),
              ),
            ],
          ),
        );
        if (confirmed != true || !context.mounted) return;
        await ref.read(readerToolsStoreProvider).restoreJson(json);
        if (!context.mounted) return;
        ref.invalidate(studyCollectionsProvider);
        ref.invalidate(readingHistoryProvider);
        _message(
          context,
          'Backup restored. Restart the app to reload settings.',
        );
      } catch (e) {
        if (context.mounted) _message(context, 'Restore failed: $e');
      }
    }

    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.save_alt),
          title: const Text('Save backup'),
          subtitle: const Text('Export personal data as JSON'),
          onTap: save,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.restore),
          title: const Text('Restore backup'),
          subtitle: const Text('Replace personal data from a backup'),
          onTap: restore,
        ),
      ],
    );
  }
}

class StudyCollectionFilter extends ConsumerStatefulWidget {
  const StudyCollectionFilter({required this.builder, super.key});
  final Widget Function(List<int>? ids) builder;
  @override
  ConsumerState<StudyCollectionFilter> createState() =>
      _StudyCollectionFilterState();
}

class _StudyCollectionFilterState extends ConsumerState<StudyCollectionFilter> {
  String? selected;
  @override
  Widget build(BuildContext context) {
    final collections =
        ref.watch(studyCollectionsProvider).value ?? const <int, String>{};
    final names = collections.values.where((s) => s.isNotEmpty).toSet().toList()
      ..sort();
    final active = names.contains(selected) ? selected : null;
    return Column(
      children: [
        if (names.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: DropdownButton<String>(
              isExpanded: true,
              value: active ?? '',
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text('All collections'),
                ),
                for (final name in names)
                  DropdownMenuItem(value: name, child: Text(name)),
              ],
              onChanged: (value) => setState(() => selected = value),
            ),
          ),
        Expanded(
          child: widget.builder(
            active == null
                ? null
                : [
                    for (final entry in collections.entries)
                      if (entry.value == active) entry.key,
                  ],
          ),
        ),
      ],
    );
  }
}

class StudyToolsBar extends ConsumerWidget {
  const StudyToolsBar({required this.studyId, super.key});
  final int studyId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> collection() async {
      final store = ref.read(readerToolsStoreProvider);
      final existing = (await store.collections())[studyId] ?? '';
      if (!context.mounted) return;
      final input = TextEditingController(text: existing);
      final name = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Study collection'),
          content: TextField(
            controller: input,
            decoration: const InputDecoration(
              labelText: 'Subject',
              hintText: 'e.g. Judgment',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, input.text.trim()),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      input.dispose();
      if (name == null) return;
      await store.setCollection(studyId, name);
      ref.invalidate(studyCollectionsProvider);
    }

    Future<void> export(bool pdf) async {
      try {
        final repo = ref.read(studyWorkspaceRepositoryProvider);
        final study = await repo.getStudyById(studyId);
        if (study == null) return;
        final verses = await repo.getStudyVerses(studyId);
        final observations = await repo.getStudyObservations(studyId);
        final research = await repo.getStudyResearchExcerpts(studyId);
        final text = [
          study.title,
          if (study.description != null) study.description!,
          '',
          'VERSES',
          for (final v in verses) ...[
            '${v.bookName} ${v.chapterNumber}:${v.verseNumber} (${v.translationName})',
            v.verseText,
            if (v.annotation != null) v.annotation!,
            '',
          ],
          'OBSERVATIONS',
          for (final o in observations) ...[
            o.title,
            o.content,
            if (o.reference != null) o.reference!,
            '',
          ],
          'RESEARCH',
          for (final r in research) ...[
            r.title,
            r.excerpt,
            [
              r.sourceTitle,
              if (r.author != null) r.author!,
              if (r.sourceReference != null) r.sourceReference!,
            ].join(' • '),
            '',
          ],
        ].join('\n');
        if (!context.mounted) return;
        if (pdf) {
          final bytes = await _documents.invokeMethod<Uint8List>('pdf', {
            'text': text,
          });
          if (bytes == null || !context.mounted) return;
          await SharePlus.instance.share(
            ShareParams(
              files: [
                XFile.fromData(
                  bytes,
                  mimeType: 'application/pdf',
                  name: 'Bible-study.pdf',
                ),
              ],
              fileNameOverrides: ['Bible-study.pdf'],
              subject: study.title,
            ),
          );
        } else {
          await SharePlus.instance.share(
            ShareParams(text: text, subject: study.title),
          );
        }
      } catch (e) {
        if (context.mounted) _message(context, 'Export failed: $e');
      }
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        TextButton.icon(
          onPressed: collection,
          icon: const Icon(Icons.folder_outlined),
          label: const Text('Collection'),
        ),
        PopupMenuButton<String>(
          tooltip: 'Export study',
          icon: const Icon(Icons.ios_share),
          onSelected: (value) => export(value == 'pdf'),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'text', child: Text('Share formatted text')),
            PopupMenuItem(value: 'pdf', child: Text('Share PDF (Android)')),
          ],
        ),
      ],
    );
  }
}
