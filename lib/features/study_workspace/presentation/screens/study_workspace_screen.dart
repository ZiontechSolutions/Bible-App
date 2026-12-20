import 'package:bible_app/core/database/app_database.dart';
import 'package:bible_app/features/study_workspace/presentation/widgets/study_editor.dart';
import 'package:bible_app/features/study_workspace/presentation/widgets/study_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../reader_tools/presentation/personal_data_controls.dart';

import '../providers/study_workspace_providers.dart';
import '../widgets/study_workspace_notes_tabs.dart';
import '../widgets/study_workspace_verses_tab.dart';

/// Adaptive entry point for the Bible Study Workspace.
///
/// Phones use the full available screen. Wider displays show the workspace
/// as a floating panel, allowing the Bible reader to remain visible behind it.
///
/// The optional initial-verse fields preserve compatibility with callers
/// opening the workspace from the Bible reader. Opening the workspace does
/// not automatically add a verse to a study.
class StudyWorkspaceScreen extends ConsumerStatefulWidget {
  const StudyWorkspaceScreen({
    super.key,
    this.initialVerse,
    this.initialBookName,
    this.initialTranslationName,
  });

  final StudyWorkspaceVerse? initialVerse;
  final String? initialBookName;
  final String? initialTranslationName;

  @override
  ConsumerState<StudyWorkspaceScreen> createState() =>
      _StudyWorkspaceScreenState();
}

class _StudyWorkspaceScreenState extends ConsumerState<StudyWorkspaceScreen> {
  int? _selectedStudyId;
  bool _showStudyList = true;
  bool _isSaving = false;

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------------------
  // Create study
  // ---------------------------------------------------------------------------

  Future<void> _createStudy() async {
    if (_isSaving) return;

    final details = await StudyEditor.show(context, saveLabel: 'Create study');

    if (!mounted || details == null) return;

    setState(() => _isSaving = true);

    try {
      final studyId = await ref
          .read(studyWorkspaceRepositoryProvider)
          .createStudy(title: details.title, description: details.description);

      if (!mounted) return;

      ref.invalidate(studyWorkspacesProvider);

      setState(() {
        _selectedStudyId = studyId;
        _showStudyList = false;
      });

      _showMessage('Study created.');
    } catch (error) {
      _showMessage('Could not create study: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Rename or edit study
  // ---------------------------------------------------------------------------

  Future<void> _renameStudy(StudyWorkspace study) async {
    if (_isSaving) return;

    final details = await StudyEditor.show(
      context,
      saveLabel: 'Save changes',
      initialTitle: study.title,
      initialDescription: study.description ?? '',
    );

    if (!mounted || details == null) return;

    setState(() => _isSaving = true);

    try {
      final updated = await ref
          .read(studyWorkspaceRepositoryProvider)
          .updateStudy(
            studyId: study.id,
            title: details.title,
            description: details.description,
          );

      if (!mounted) return;

      ref.invalidate(studyWorkspacesProvider);

      _showMessage(updated ? 'Study updated.' : 'Study could not be found.');
    } catch (error) {
      _showMessage('Could not update study: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Delete study
  // ---------------------------------------------------------------------------

  Future<void> _deleteStudy(StudyWorkspace study) async {
    if (_isSaving) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Delete study?'),
        content: Text(
          'Delete "${study.title}" and all its collected verses, observations, '
          'and research excerpts? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    setState(() => _isSaving = true);

    try {
      await ref.read(studyWorkspaceRepositoryProvider).deleteStudy(study.id);

      if (!mounted) return;

      ref.invalidate(studyWorkspacesProvider);

      setState(() {
        if (_selectedStudyId == study.id) {
          _selectedStudyId = null;
          _showStudyList = true;
        }
      });

      _showMessage('Study deleted.');
    } catch (error) {
      _showMessage('Could not delete study: $error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Switch between studies
  // ---------------------------------------------------------------------------

  Future<void> _showStudyPicker(List<StudyWorkspace> studies) async {
    if (studies.isEmpty) {
      _showMessage('Create a study before switching studies.');
      return;
    }

    final selectedId = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.72,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(
                title: Text(
                  'Open a study',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              ...studies.map(
                (study) => ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(study.title),
                  subtitle: study.description?.trim().isNotEmpty == true
                      ? Text(
                          study.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                  trailing: study.id == _selectedStudyId
                      ? Icon(
                          Icons.check_circle,
                          color: Theme.of(sheetContext).colorScheme.primary,
                        )
                      : null,
                  onTap: () {
                    Navigator.of(sheetContext).pop(study.id);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted || selectedId == null) return;

    setState(() {
      _selectedStudyId = selectedId;
      _showStudyList = false;
    });
  }

  void _openStudy(StudyWorkspace study) {
    setState(() {
      _selectedStudyId = study.id;
      _showStudyList = false;
    });
  }

  // ---------------------------------------------------------------------------
  // Main responsive layout
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final studiesAsync = ref.watch(studyWorkspacesProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 800;

    final content = studiesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _LoadError(
        error: error,
        onRetry: () => ref.invalidate(studyWorkspacesProvider),
      ),
      data: (studies) {
        StudyWorkspace? selectedStudy;

        for (final study in studies) {
          if (study.id == _selectedStudyId) {
            selectedStudy = study;
            break;
          }
        }

        // Return to the study list if the selected study no longer exists.
        if (_selectedStudyId != null && selectedStudy == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _selectedStudyId == null) return;

            setState(() {
              _selectedStudyId = null;
              _showStudyList = true;
            });
          });
        }

        if (isWide) {
          return _buildWideLayout(
            studies: studies,
            selectedStudy: selectedStudy,
          );
        }

        return _buildPhoneLayout(
          studies: studies,
          selectedStudy: selectedStudy,
        );
      },
    );

    // Wide displays use a floating panel rather than a full-screen Scaffold.
    if (isWide) {
      return Material(
        type: MaterialType.transparency,
        child: Center(child: content),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bible Study Workspace'),
        leading: IconButton(
          tooltip: 'Return to Bible reader',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Create study',
            icon: const Icon(Icons.add),
            onPressed: _isSaving ? null : _createStudy,
          ),
        ],
      ),
      body: content,
    );
  }

  // ---------------------------------------------------------------------------
  // Phone layout
  // ---------------------------------------------------------------------------

  Widget _buildPhoneLayout({
    required List<StudyWorkspace> studies,
    required StudyWorkspace? selectedStudy,
  }) {
    if (selectedStudy != null && !_showStudyList) {
      return Column(
        children: [
          _StudyWorkspaceHeader(
            study: selectedStudy,
            isBusy: _isSaving,
            onBack: () {
              setState(() => _showStudyList = true);
            },
            onRename: () => _renameStudy(selectedStudy),
            onDelete: () => _deleteStudy(selectedStudy),
            onSwitchStudy: () => _showStudyPicker(studies),
          ),
          Expanded(
            child: _StudyContents(
              studyId: selectedStudy.id,
              initialVerse: widget.initialVerse,
              initialBookName: widget.initialBookName,
              initialTranslationName: widget.initialTranslationName,
            ),
          ),
        ],
      );
    }

    return _StudyListView(
      studies: studies,
      selectedStudyId: _selectedStudyId,
      onCreate: _createStudy,
      onOpen: _openStudy,
      onRename: _renameStudy,
      onDelete: _deleteStudy,
      isBusy: _isSaving,
    );
  }

  // ---------------------------------------------------------------------------
  // Wide-screen floating panel
  // ---------------------------------------------------------------------------

  Widget _buildWideLayout({
    required List<StudyWorkspace> studies,
    required StudyWorkspace? selectedStudy,
  }) {
    return Container(
      width: 760,
      constraints: const BoxConstraints(maxWidth: 760, maxHeight: 820),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
            child: Row(
              children: [
                const Icon(Icons.menu_book_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Bible Study Workspace',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Create study',
                  onPressed: _isSaving ? null : _createStudy,
                  icon: const Icon(Icons.add),
                ),
                IconButton(
                  tooltip: 'Close workspace',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: 250,
                  child: _StudyListView(
                    studies: studies,
                    selectedStudyId: _selectedStudyId,
                    onCreate: _createStudy,
                    onOpen: _openStudy,
                    onRename: _renameStudy,
                    onDelete: _deleteStudy,
                    compact: true,
                    isBusy: _isSaving,
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: selectedStudy == null
                      ? const _WorkspaceEmptyState(
                          title: 'Select a study',
                          message:
                              'Open an existing study or create a new one.',
                        )
                      : Column(
                          children: [
                            _StudyWorkspaceHeader(
                              study: selectedStudy,
                              isBusy: _isSaving,
                              onBack: () {
                                setState(() {
                                  _selectedStudyId = null;
                                  _showStudyList = true;
                                });
                              },
                              onRename: () => _renameStudy(selectedStudy),
                              onDelete: () => _deleteStudy(selectedStudy),
                              onSwitchStudy: () => _showStudyPicker(studies),
                            ),
                            Expanded(
                              child: _StudyContents(
                                studyId: selectedStudy.id,
                                initialVerse: widget.initialVerse,
                                initialBookName: widget.initialBookName,
                                initialTranslationName:
                                    widget.initialTranslationName,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Reusable study list adapter
// =============================================================================

/// Connects the reusable [StudyList] widget to this screen's callbacks.
class _StudyListView extends StatelessWidget {
  const _StudyListView({
    required this.studies,
    required this.selectedStudyId,
    required this.onCreate,
    required this.onOpen,
    required this.onRename,
    required this.onDelete,
    this.compact = false,
    this.isBusy = false,
  });

  final List<StudyWorkspace> studies;
  final int? selectedStudyId;
  final VoidCallback onCreate;
  final ValueChanged<StudyWorkspace> onOpen;
  final ValueChanged<StudyWorkspace> onRename;
  final ValueChanged<StudyWorkspace> onDelete;
  final bool compact;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return StudyCollectionFilter(
      builder: (ids) => StudyList(
        studies: ids == null
            ? studies
            : studies.where((s) => ids.contains(s.id)).toList(),
        selectedStudyId: selectedStudyId,
        onCreate: onCreate,
        onOpen: onOpen,
        onRename: onRename,
        onDelete: onDelete,
        compact: compact,
        emptyTitle: 'No studies yet',
        emptyMessage:
            'Create a study to collect Bible verses, record observations, '
            'and save research excerpts.',
      ),
    );
  }
}

// =============================================================================
// Selected study header
// =============================================================================

class _StudyWorkspaceHeader extends StatelessWidget {
  const _StudyWorkspaceHeader({
    required this.study,
    required this.onBack,
    required this.onRename,
    required this.onDelete,
    required this.onSwitchStudy,
    this.isBusy = false,
  });

  final StudyWorkspace study;
  final VoidCallback onBack;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final VoidCallback onSwitchStudy;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Study list',
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  study.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (study.description?.trim().isNotEmpty == true)
                  Text(
                    study.description!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            enabled: !isBusy,
            tooltip: 'Study actions',
            onSelected: (value) {
              switch (value) {
                case 'switch':
                  onSwitchStudy();
                case 'rename':
                  onRename();
                case 'delete':
                  onDelete();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'switch', child: Text('Switch study')),
              PopupMenuItem(value: 'rename', child: Text('Rename study')),
              PopupMenuItem(value: 'delete', child: Text('Delete study')),
            ],
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Study content tabs
// =============================================================================

/// Displays the Verses, Observations, and Research sections.
class _StudyContents extends StatelessWidget {
  const _StudyContents({
    required this.studyId,
    this.initialVerse,
    this.initialBookName,
    this.initialTranslationName,
  });

  final int studyId;
  final StudyWorkspaceVerse? initialVerse;
  final String? initialBookName;
  final String? initialTranslationName;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          StudyToolsBar(studyId: studyId),
          const TabBar(
            isScrollable: true,
            tabs: [
              Tab(icon: Icon(Icons.menu_book_outlined), text: 'Verses'),
              Tab(icon: Icon(Icons.lightbulb_outline), text: 'Observations'),
              Tab(icon: Icon(Icons.library_books_outlined), text: 'Research'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                StudyWorkspaceVersesTab(studyId: studyId),
                StudyWorkspaceObservationsTab(studyId: studyId),
                StudyWorkspaceResearchTab(studyId: studyId),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// Loading error
// =============================================================================

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 42),
              const SizedBox(height: 12),
              Text(
                'Could not load your studies.',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '$error',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// Empty state
// =============================================================================

class _WorkspaceEmptyState extends StatelessWidget {
  const _WorkspaceEmptyState({required this.title, required this.message});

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
                Icons.menu_book_outlined,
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
