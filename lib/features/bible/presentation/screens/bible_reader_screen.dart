import 'dart:async';

import 'package:bible_app/core/providers/repository_providers.dart';
import 'package:bible_app/features/bible/presentation/providers/bible_selection.dart';
import 'package:bible_app/features/bible/presentation/providers/bible_verse_interaction_provider.dart';
import 'package:bible_app/features/saved/presentation/providers/saved_providers.dart';
import 'package:bible_app/features/saved/presentation/widgets/highlight_color_sheet.dart';
import 'package:bible_app/features/study_workspace/presentation/providers/study_workspace_providers.dart';
import 'package:bible_app/features/study_workspace/presentation/screens/study_workspace_screen.dart';
import 'package:bible_app/features/study_workspace/presentation/widgets/floating_study_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/shell/app_shell.dart';

import '../../domain/models/bible_verse.dart';
import '../providers/bible_providers.dart';
import '../providers/bible_reader_provider.dart';
import '../providers/bible_reader_state.dart';
import '../../data/red_letter_verse_references.dart';
import '../providers/bible_reader_target.dart';
import '../providers/bible_reader_target_provider.dart';
import '../../../settings/presentation/providers/settings_providers.dart';
import '../../../notes/presentation/widgets/chapter_comments_sheet.dart';
import '../../../reader_tools/presentation/reader_tools_provider.dart';
import '../../../reader_tools/presentation/reader_tools_screens.dart';
import '../../../reader_tools/presentation/reader_search_navigation.dart';
import '../../../reader_tools/presentation/narration.dart';
import '../widgets/selectable_highlighted_verse.dart';
import 'bible_reference_selector_screen.dart';

class BibleReaderScreen extends ConsumerWidget {
  const BibleReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readerAsync = ref.watch(bibleReaderProvider);

    return Scaffold(
      body: readerAsync.when(
        loading: () => const _ReaderLoading(),
        error: (error, stackTrace) => _ReaderError(
          error: error,
          onRetry: () => ref.invalidate(bibleReaderProvider),
        ),
        data: (readerState) => _BibleReaderBody(readerState: readerState),
      ),
      floatingActionButton: const FloatingStudyButton(
        tooltip: 'Open Bible Study Workspace',
        label: 'Study',
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reader body
// ---------------------------------------------------------------------------

class _BibleReaderBody extends ConsumerStatefulWidget {
  const _BibleReaderBody({required this.readerState});

  final BibleReaderState readerState;

  @override
  ConsumerState<_BibleReaderBody> createState() => _BibleReaderBodyState();
}

class _BibleReaderBodyState extends ConsumerState<_BibleReaderBody> {
  final Map<int, GlobalKey> _verseKeys = <int, GlobalKey>{};
  Timer? _historyTimer;

  String? _openingTargetKey;
  String? _scrollingTargetKey;

  @override
  void initState() {
    super.initState();
    AppShell.readerChromeVisible.value = true;
  }

  @override
  void dispose() {
    _historyTimer?.cancel();
    AppShell.readerChromeVisible.value = true;
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _BibleReaderBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldSelection = oldWidget.readerState.selection;
    final selection = widget.readerState.selection;
    if (oldSelection.bookId != selection.bookId ||
        oldSelection.chapterNumber != selection.chapterNumber ||
        oldSelection.versionId != selection.versionId) {
      ref.read(currentReadingVerseProvider.notifier).setVerse(1);
    }
  }

  void _setCurrentVerse(int verseNumber) {
    ref.read(currentReadingVerseProvider.notifier).setVerse(verseNumber);
    final s = widget.readerState.selection;
    _historyTimer?.cancel();
    _historyTimer = Timer(const Duration(milliseconds: 700), () async {
      if (!mounted) return;
      await ref
          .read(readerToolsStoreProvider)
          .visit(s.versionId, s.bookId, s.chapterNumber, verseNumber);
      if (mounted) ref.invalidate(readingHistoryProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = ref.watch(bibleReaderTargetProvider);

    _processTarget(target: target, readerState: widget.readerState);

    return NotificationListener<UserScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.axis == Axis.vertical &&
            notification.direction != ScrollDirection.idle) {
          AppShell.readerChromeVisible.value =
              notification.direction == ScrollDirection.forward;
        }
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Keep the full reading width on phones and most tablets. The
          // persistent book panel is useful only on larger tablet/desktop sizes.
          final isWide = constraints.maxWidth >= 1100;

          if (isWide) {
            return _WideReaderLayout(
              readerState: widget.readerState,
              verseKeys: _verseKeys,
              onCurrentVerseChanged: _setCurrentVerse,
            );
          }

          return _CompactReaderLayout(
            readerState: widget.readerState,
            verseKeys: _verseKeys,
            onCurrentVerseChanged: _setCurrentVerse,
          );
        },
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Target processing
  // -------------------------------------------------------------------------

  void _processTarget({
    required BibleReaderTarget? target,
    required BibleReaderState readerState,
  }) {
    if (target == null) {
      return;
    }

    final targetKey = _targetKey(target);

    final selectionMatches =
        readerState.selection.versionId == target.versionId &&
        readerState.selection.bookId == target.bookId &&
        readerState.selection.chapterNumber == target.chapterNumber;

    if (!selectionMatches) {
      if (_openingTargetKey == targetKey) {
        return;
      }

      _openingTargetKey = targetKey;

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) {
          return;
        }

        try {
          await ref
              .read(bibleReaderProvider.notifier)
              .openAt(
                versionId: target.versionId,
                bookId: target.bookId,
                chapterNumber: target.chapterNumber,
              );
        } catch (_) {
          if (!mounted) {
            return;
          }

          _openingTargetKey = null;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Unable to open the selected Scripture.'),
            ),
          );
        }
      });

      return;
    }

    _openingTargetKey = null;

    if (_scrollingTargetKey == targetKey) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToTarget(target: target, targetKey: targetKey);
    });
  }

  // -------------------------------------------------------------------------
  // Exact verse scrolling
  // -------------------------------------------------------------------------

  Future<void> _scrollToTarget({
    required BibleReaderTarget target,
    required String targetKey,
  }) async {
    if (!mounted) {
      return;
    }

    if (_scrollingTargetKey == targetKey) {
      return;
    }

    _scrollingTargetKey = targetKey;

    try {
      final verseContext = await _waitForVerseContext(
        verseNumber: target.verseNumber,
      );

      if (!mounted) {
        return;
      }

      if (verseContext == null) {
        _scrollingTargetKey = null;
        return;
      }

      await Scrollable.ensureVisible(
        // ignore: use_build_context_synchronously
        verseContext,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
        alignment: 0.22,
      );

      if (!mounted) {
        return;
      }

      await Future<void>.delayed(const Duration(milliseconds: 150));

      if (!mounted) {
        return;
      }

      if (identical(ref.read(bibleReaderTargetProvider), target)) {
        ref.read(bibleReaderTargetProvider.notifier).clear();
      }
    } finally {
      if (_scrollingTargetKey == targetKey) _scrollingTargetKey = null;
    }
  }

  Future<BuildContext?> _waitForVerseContext({required int verseNumber}) async {
    const maxAttempts = 30;
    const retryDelay = Duration(milliseconds: 50);

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      if (!mounted) {
        return null;
      }

      final key = _verseKeys[verseNumber];
      final context = key?.currentContext;

      if (context != null) {
        return context;
      }

      await Future<void>.delayed(retryDelay);
    }

    return null;
  }

  String _targetKey(BibleReaderTarget target) {
    return '${target.versionId}:'
        '${target.bookId}:'
        '${target.chapterNumber}:'
        '${target.verseNumber}';
  }
}

// ---------------------------------------------------------------------------
// Compact phone layout
// ---------------------------------------------------------------------------

class _CompactReaderLayout extends StatelessWidget {
  const _CompactReaderLayout({
    required this.readerState,
    required this.verseKeys,
    required this.onCurrentVerseChanged,
  });

  final BibleReaderState readerState;
  final Map<int, GlobalKey> verseKeys;
  final ValueChanged<int> onCurrentVerseChanged;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      // _ReaderAppBar already applies the top system inset. Avoid reserving
      // that space twice so more of the chapter remains visible.
      top: false,
      child: Column(
        children: [
          _CollapsibleReaderAppBar(readerState: readerState),
          const ReaderSearchNavigation(),
          const _VerseActionBar(),
          const Divider(height: 1),
          Expanded(
            child: _SwipeNavigationArea(
              readerState: readerState,
              child: _ScriptureArea(
                readerState: readerState,
                verseKeys: verseKeys,
                onCurrentVerseChanged: onCurrentVerseChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Tablet / landscape / wide layout
// ---------------------------------------------------------------------------

class _WideReaderLayout extends StatelessWidget {
  const _WideReaderLayout({
    required this.readerState,
    required this.verseKeys,
    required this.onCurrentVerseChanged,
  });

  final BibleReaderState readerState;
  final Map<int, GlobalKey> verseKeys;
  final ValueChanged<int> onCurrentVerseChanged;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        children: [
          _CollapsibleReaderAppBar(readerState: readerState),
          const ReaderSearchNavigation(),
          const Divider(height: 1),
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: 220,
                  child: _WideBookPanel(readerState: readerState),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Column(
                    children: [
                      const _VerseActionBar(),
                      const Divider(height: 1),
                      Expanded(
                        child: _SwipeNavigationArea(
                          readerState: readerState,
                          child: _ScriptureArea(
                            readerState: readerState,
                            verseKeys: verseKeys,
                            onCurrentVerseChanged: onCurrentVerseChanged,
                          ),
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

// ---------------------------------------------------------------------------
// Swipe navigation
// ---------------------------------------------------------------------------

class _SwipeNavigationArea extends ConsumerStatefulWidget {
  const _SwipeNavigationArea({required this.readerState, required this.child});

  final BibleReaderState readerState;
  final Widget child;

  @override
  ConsumerState<_SwipeNavigationArea> createState() =>
      _SwipeNavigationAreaState();
}

class _SwipeNavigationAreaState extends ConsumerState<_SwipeNavigationArea> {
  double _dragDistance = 0;

  static const double _minimumSwipeDistance = 70;
  static const double _minimumSwipeVelocity = 350;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) {
        _dragDistance = 0;
      },
      onHorizontalDragUpdate: (details) {
        _dragDistance += details.delta.dx;
      },
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;

        final isLongEnough = _dragDistance.abs() >= _minimumSwipeDistance;

        final isFastEnough = velocity.abs() >= _minimumSwipeVelocity;

        if (!isLongEnough && !isFastEnough) {
          return;
        }

        final readerNotifier = ref.read(bibleReaderProvider.notifier);

        final selectionNotifier = ref.read(selectedBibleVerseProvider.notifier);

        if (_dragDistance < 0 || velocity < 0) {
          if (!widget.readerState.canGoNext) {
            return;
          }

          selectionNotifier.clear();
          readerNotifier.goToNextChapter();
          return;
        }

        if (!widget.readerState.canGoPrevious) {
          return;
        }

        selectionNotifier.clear();
        readerNotifier.goToPreviousChapter();
      },
      child: widget.child,
    );
  }
}

// ---------------------------------------------------------------------------
// App bar
// ---------------------------------------------------------------------------

class _CollapsibleReaderAppBar extends StatelessWidget {
  const _CollapsibleReaderAppBar({required this.readerState});

  final BibleReaderState readerState;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppShell.readerChromeVisible,
      builder: (context, visible, _) => AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        alignment: Alignment.topCenter,
        child: ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: visible ? 1 : 0,
            child: _ReaderAppBar(readerState: readerState),
          ),
        ),
      ),
    );
  }
}

class _ReaderAppBar extends ConsumerWidget {
  const _ReaderAppBar({required this.readerState});

  final BibleReaderState readerState;

  Future<void> _chooseParallelVersions(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final versions = await ref.read(bibleVersionsProvider.future);
    if (!context.mounted) return;
    if (versions.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Two Bible translations are needed for parallel reading.',
          ),
        ),
      );
      return;
    }

    final saved = ref.read(parallelVersionSelectionProvider);
    final defaults = <int>[
      for (final code in const ['KJV', 'SWA'])
        for (final version in versions)
          if (version.code == code) version.id,
    ];
    var selected = List<int>.from(saved.length == 2 ? saved : defaults.take(2));

    final result = await showModalBottomSheet<List<int>>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Parallel translations',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Choose two versions to compare. Selected: ${selected.length}/2.',
              ),
              const SizedBox(height: 8),
              for (final version in versions)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: selected.contains(version.id),
                  title: Text(version.name),
                  subtitle: Text(version.code),
                  onChanged: (checked) {
                    setSheetState(() {
                      if (checked == true && selected.length < 2) {
                        selected = [...selected, version.id];
                      } else if (checked != true) {
                        selected = selected
                            .where((id) => id != version.id)
                            .toList();
                      }
                    });
                  },
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: selected.length == 2
                      ? () => Navigator.of(sheetContext).pop(selected)
                      : null,
                  child: const Text('Use these translations'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (result == null || !context.mounted) return;
    ref.read(parallelVersionSelectionProvider.notifier).setVersions(result);
    ref.invalidate(currentParallelBibleVersesProvider);
  }

  Future<void> _openReferenceSelector(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BibleReferenceSelectorScreen(
          initialBookId: readerState.selection.bookId,
          initialChapterNumber: readerState.selection.chapterNumber,
          initialVersionId: readerState.selection.versionId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookAsync = ref.watch(currentBibleBookProvider);
    final versionsAsync = ref.watch(bibleVersionsProvider);
    final currentReadingVerse = ref.watch(currentReadingVerseProvider);
    final selectedVersionCode = versionsAsync.maybeWhen(
      data: (versions) {
        for (final version in versions) {
          if (version.id == readerState.selection.versionId) {
            return version.code.toUpperCase();
          }
        }
        return '';
      },
      orElse: () => '',
    );
    final bookTitle = bookAsync.maybeWhen(
      data: (book) => book == null
          ? 'Bible'
          : selectedVersionCode == 'SWA'
          ? book.swahiliName
          : book.englishName,
      orElse: () => 'Bible',
    );
    final verseNumber = currentReadingVerse;
    final redLettersEnabled = ref.watch(redLetterModeProvider);

    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
          child: Row(
            children: [
              IconButton(
                onPressed: AppShell.openDrawer,
                tooltip: 'Open menu',
                icon: Icon(
                  Icons.menu_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              Expanded(
                child: Material(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest
                      .withValues(alpha: .42),
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: () => _openReferenceSelector(context),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              bookTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Text(
                                '${readerState.selection.chapterNumber}:$verseNumber',
                                maxLines: 1,
                                style: Theme.of(context).textTheme.labelLarge
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Parallel translations',
                padding: const EdgeInsets.all(8),
                onSelected: (value) {
                  if (value == 'choose') {
                    _chooseParallelVersions(context, ref);
                    return;
                  }
                  final mode = value == 'single'
                      ? BibleDisplayMode.kjv
                      : BibleDisplayMode.parallel;
                  ref.read(bibleReaderProvider.notifier).setDisplayMode(mode);
                  ref.read(selectedBibleVerseProvider.notifier).clear();
                },
                itemBuilder: (context) => [
                  if (readerState.selection.displayMode !=
                      BibleDisplayMode.parallel)
                    const PopupMenuItem(
                      value: 'parallel',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.compare_arrows_rounded),
                        title: Text('Compare two translations'),
                      ),
                    ),
                  if (readerState.selection.displayMode ==
                      BibleDisplayMode.parallel) ...[
                    const PopupMenuItem(
                      value: 'choose',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.translate_rounded),
                        title: Text('Choose translations'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'single',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.view_agenda_outlined),
                        title: Text('Show one translation'),
                      ),
                    ),
                  ],
                ],
                icon: Icon(
                  Icons.compare_arrows_rounded,
                  color:
                      readerState.selection.displayMode ==
                          BibleDisplayMode.parallel
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              IconButton(
                tooltip: redLettersEnabled
                    ? 'Turn red letters off'
                    : 'Turn red letters on',
                onPressed: () =>
                    ref.read(redLetterModeProvider.notifier).toggle(),
                icon: Icon(
                  Icons.format_color_text_rounded,
                  color: redLettersEnabled
                      ? Theme.of(context).brightness == Brightness.dark
                            ? const Color(0xFFFF8A80)
                            : const Color(0xFFB3261E)
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              _ReaderMoreMenu(readerState: readerState),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Version
// ---------------------------------------------------------------------------

// ignore: unused_element
class _VersionButton extends ConsumerWidget {
  const _VersionButton({required this.versionId});

  final int versionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionsAsync = ref.watch(bibleVersionsProvider);

    final currentCode = versionsAsync.maybeWhen(
      data: (versions) {
        for (final version in versions) {
          if (version.id == versionId) {
            return version.code;
          }
        }

        return 'KJV';
      },
      orElse: () => 'KJV',
    );

    return PopupMenuButton<int>(
      tooltip: 'Bible version',
      onSelected: (id) {
        ref.read(bibleReaderProvider.notifier).selectVersion(id);

        ref.read(selectedBibleVerseProvider.notifier).clear();
      },
      itemBuilder: (context) {
        return versionsAsync.when(
          loading: () => const [
            PopupMenuItem<int>(
              enabled: false,
              child: Text('Loading versions...'),
            ),
          ],
          error: (error, stackTrace) => const [
            PopupMenuItem<int>(
              enabled: false,
              child: Text('Unable to load versions'),
            ),
          ],
          data: (versions) => versions
              .map(
                (version) => PopupMenuItem<int>(
                  value: version.id,
                  child: Text(
                    '${version.code} — '
                    '${version.name}',
                  ),
                ),
              )
              .toList(),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          currentCode,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Display mode
// ---------------------------------------------------------------------------

// ignore: unused_element
class _DisplayModeButton extends ConsumerWidget {
  const _DisplayModeButton({required this.mode});

  final BibleDisplayMode mode;

  String get _label {
    switch (mode) {
      case BibleDisplayMode.kjv:
        return 'KJV';
      case BibleDisplayMode.swahili:
        return 'SWA';
      case BibleDisplayMode.parallel:
        return '2x';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<BibleDisplayMode>(
      tooltip: 'Display mode',
      onSelected: (selectedMode) {
        ref.read(bibleReaderProvider.notifier).setDisplayMode(selectedMode);

        ref.read(selectedBibleVerseProvider.notifier).clear();
      },
      itemBuilder: (context) => const [
        PopupMenuItem(value: BibleDisplayMode.kjv, child: Text('KJV')),
        PopupMenuItem(value: BibleDisplayMode.swahili, child: Text('Swahili')),
        PopupMenuItem(
          value: BibleDisplayMode.parallel,
          child: Text('Parallel'),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          _label,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// More menu
// ---------------------------------------------------------------------------

class _ReaderMoreMenu extends ConsumerStatefulWidget {
  const _ReaderMoreMenu({required this.readerState});

  final BibleReaderState readerState;

  @override
  ConsumerState<_ReaderMoreMenu> createState() => _ReaderMoreMenuState();
}

class _ReaderMoreMenuState extends ConsumerState<_ReaderMoreMenu> {
  static const MethodChannel _readerControls = MethodChannel(
    'bible_app/reader_controls',
  );

  bool _fullscreen = false;
  Timer? _keepAwakeTimer;
  String _keepAwakeLabel = 'Off';

  Future<void> _setKeepAwake(Duration? duration) async {
    _keepAwakeTimer?.cancel();
    _keepAwakeTimer = null;
    try {
      await _readerControls.invokeMethod<void>('setKeepScreenOn', {
        'enabled': duration != Duration.zero,
      });
    } on MissingPluginException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Screen-awake control is unavailable on this platform.',
            ),
          ),
        );
      }
      return;
    } on PlatformException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Unable to change screen-awake setting: ${error.message ?? error.code}',
            ),
          ),
        );
      }
      return;
    }

    if (!mounted) return;
    setState(
      () => _keepAwakeLabel = duration == Duration.zero
          ? 'Off'
          : _durationLabel(duration),
    );
    if (duration != null && duration != Duration.zero) {
      _keepAwakeTimer = Timer(duration, () => _setKeepAwake(Duration.zero));
    }
  }

  String _durationLabel(Duration? duration) {
    if (duration == null) return 'Until turned off';
    if (duration.inMinutes < 60) return '${duration.inMinutes} minutes';
    return '${duration.inHours} hour${duration.inHours == 1 ? '' : 's'}';
  }

  Future<void> _chooseKeepAwakeDuration() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Keep screen on while reading')),
            for (final item in const <(String, String)>[
              ('15 minutes', '15m'),
              ('30 minutes', '30m'),
              ('1 hour', '1h'),
              ('Until turned off', 'until'),
              ('Turn off', 'off'),
            ])
              ListTile(
                title: Text(item.$1),
                trailing: _keepAwakeLabel == item.$1
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(item.$2),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final duration = switch (choice) {
      '15m' => const Duration(minutes: 15),
      '30m' => const Duration(minutes: 30),
      '1h' => const Duration(hours: 1),
      'until' => null,
      _ => Duration.zero,
    };
    await _setKeepAwake(duration);
  }

  Future<void> _setFullscreen(bool enabled) async {
    await SystemChrome.setEnabledSystemUIMode(
      enabled ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    if (mounted) setState(() => _fullscreen = enabled);
  }

  Future<void> _openTextSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ReaderTextSettingsSheet(),
    );
  }

  Future<void> _openChapterComments() async {
    final selection = widget.readerState.selection;
    final repository = ref.read(bibleRepositoryProvider);
    final chapter = await repository.getChapter(
      selection.bookId,
      selection.chapterNumber,
    );
    final book = await repository.getBook(selection.bookId);
    final versions = await ref.read(bibleVersionsProvider.future);
    final useSwahiliName = versions.any(
      (version) =>
          version.id == selection.versionId &&
          version.code.toUpperCase() == 'SWA',
    );
    if (!mounted) return;
    if (chapter == null || book == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chapter details could not be loaded.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: .78,
        child: ChapterCommentsSheet(
          versionId: selection.versionId,
          bookId: selection.bookId,
          chapterId: chapter.id,
          bookName: useSwahiliName ? book.swahiliName : book.englishName,
          chapterNumber: selection.chapterNumber,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _keepAwakeTimer?.cancel();
    unawaited(
      _readerControls
          .invokeMethod<void>('setKeepScreenOn', {'enabled': false})
          .catchError((Object _) {}),
    );
    if (_fullscreen) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final versionsAsync = ref.watch(bibleVersionsProvider);
    final rulerEnabled = ref.watch(readingRulerProvider);
    return PopupMenuButton<String>(
      tooltip: 'Reader options',
      icon: const Icon(Icons.keyboard_arrow_left_rounded),
      onSelected: (value) {
        if (value.startsWith('version:')) {
          final id = int.tryParse(value.substring('version:'.length));
          if (id != null) {
            ref.read(bibleReaderProvider.notifier).selectVersion(id);
            ref.read(selectedBibleVerseProvider.notifier).clear();
          }
        }
        if (value == 'font') _openTextSettings();
        if (value == 'fullscreen') _setFullscreen(!_fullscreen);
        if (value == 'chapter-notes') _openChapterComments();
        if (value == 'keep-awake') _chooseKeepAwakeDuration();
        if (value == 'audio') {
          final s = widget.readerState.selection;
          final verse = ref.read(currentReadingVerseProvider);
          showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => NarrationSheet(
              version: s.versionId,
              book: s.bookId,
              chapter: s.chapterNumber,
              verse: verse,
            ),
          );
        }
        if (value == 'ruler') {
          final ruler = ref.read(readingRulerProvider);
          ref
              .read(appSettingsProvider.notifier)
              .setBool('reading_ruler', !ruler);
        }
        if (value == 'history') {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ReadingHistoryScreen(),
            ),
          );
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'audio',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.volume_up_outlined),
            title: Text('Audio reading'),
          ),
        ),
        PopupMenuItem(
          value: 'ruler',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.view_stream_outlined),
            title: Text(
              rulerEnabled ? 'Hide reading ruler' : 'Show reading ruler',
            ),
          ),
        ),
        const PopupMenuItem(
          value: 'history',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.history),
            title: Text('Reading history'),
          ),
        ),
        const PopupMenuItem<String>(
          enabled: false,
          child: Text('Bible version'),
        ),
        ...versionsAsync.maybeWhen(
          data: (versions) => versions
              .map(
                (version) => PopupMenuItem<String>(
                  value: 'version:${version.id}',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      version.id == widget.readerState.selection.versionId
                          ? Icons.check_circle
                          : Icons.menu_book_outlined,
                    ),
                    title: Text(version.name),
                    subtitle: Text(version.code),
                  ),
                ),
              )
              .toList(),
          orElse: () => <PopupMenuEntry<String>>[],
        ),
        const PopupMenuItem<String>(
          value: 'chapter-notes',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.sticky_note_2_outlined),
            title: Text('Chapter notes'),
          ),
        ),
        const PopupMenuItem<String>(
          value: 'font',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.text_fields_rounded),
            title: Text('Text settings'),
          ),
        ),
        PopupMenuItem<String>(
          value: 'keep-awake',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.visibility_outlined),
            title: const Text('Keep screen on'),
            subtitle: Text(_keepAwakeLabel),
          ),
        ),
        PopupMenuItem<String>(
          value: 'fullscreen',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              _fullscreen
                  ? Icons.fullscreen_exit_rounded
                  : Icons.fullscreen_rounded,
            ),
            title: Text(_fullscreen ? 'Exit full screen' : 'Full screen'),
          ),
        ),
      ],
    );
  }
}

class _ReaderTextSettingsSheet extends ConsumerWidget {
  const _ReaderTextSettingsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = ref.watch(scriptureFontSizeProvider);
    final family = ref.watch(scriptureFontFamilyProvider);
    final showNumbers = ref.watch(showVerseNumbersProvider);
    final notifier = ref.read(appSettingsProvider.notifier);
    const fonts = <String>['Roboto', 'Georgia', 'Serif', 'Sans-serif'];

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reading appearance',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: Text('Scripture text size')),
                IconButton(
                  tooltip: 'Decrease text size',
                  onPressed: size <= 12
                      ? null
                      : () => notifier.setDouble(
                          'scripture_font_size',
                          (size - 1).clamp(12, 34).toDouble(),
                        ),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '${size.round()} sp',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                IconButton(
                  tooltip: 'Increase text size',
                  onPressed: size >= 34
                      ? null
                      : () => notifier.setDouble(
                          'scripture_font_size',
                          (size + 1).clamp(12, 34).toDouble(),
                        ),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            Slider(
              min: 12,
              max: 34,
              divisions: 22,
              value: size.clamp(12, 34).toDouble(),
              label: '${size.round()} sp',
              onChanged: (value) => notifier.setDouble(
                'scripture_font_size',
                value.roundToDouble(),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: fonts.contains(family) ? family : 'Roboto',
              decoration: const InputDecoration(
                labelText: 'Font family',
                border: OutlineInputBorder(),
              ),
              items: fonts
                  .map(
                    (font) => DropdownMenuItem(
                      value: font,
                      child: Text(font, style: TextStyle(fontFamily: font)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  notifier.setString('scripture_font_family', value);
                }
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Show verse numbers'),
              value: showNumbers,
              onChanged: (value) =>
                  notifier.setBool('show_verse_numbers', value),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await notifier.setDouble('scripture_font_size', 18);
                  await notifier.setString('scripture_font_family', 'Roboto');
                  await notifier.setBool('show_verse_numbers', true);
                },
                icon: const Icon(Icons.restart_alt),
                label: const Text('Reset'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verse action bar
// ---------------------------------------------------------------------------

class _VerseActionBar extends ConsumerWidget {
  const _VerseActionBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedVerses = ref.watch(selectedBibleVerseProvider);
    final verse = selectedVerses.isEmpty ? null : selectedVerses.last;

    if (verse == null) {
      return const SizedBox.shrink();
    }

    final bookAsync = ref.watch(bibleBookProvider(verse.bookId));
    final versionsAsync = ref.watch(bibleVersionsProvider);

    // Resolve the translation used by this exact verse.
    final translationCode = versionsAsync.maybeWhen(
      data: (versions) {
        for (final version in versions) {
          if (version.id == verse.versionId) {
            return version.code.toUpperCase();
          }
        }
        return '';
      },
      orElse: () => '',
    );

    // Resolve the correct book name for that translation.
    final bookName = bookAsync.maybeWhen(
      data: (book) {
        if (book == null) {
          return 'Scripture';
        }

        if (translationCode == 'SWA') {
          return book.swahiliName;
        }

        return book.englishName;
      },
      orElse: () => 'Scripture',
    );
    final hasBookName = bookAsync.maybeWhen(
      data: (book) => book != null,
      orElse: () => false,
    );

    if (selectedVerses.length > 1) {
      final reference = _formatSelectionReference(
        selectedVerses,
        bookName: bookName,
      );

      return Material(
        elevation: 1,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('${selectedVerses.length} verses selected'),
                ),
                _VerseActionButton(
                  icon: Icons.copy_outlined,
                  label: 'Copy',
                  onPressed: hasBookName
                      ? () => _copySelectedVerses(
                          context,
                          selectedVerses,
                          bookName,
                        )
                      : null,
                ),
                _VerseActionButton(
                  icon: Icons.share_outlined,
                  label: 'Share',
                  onPressed: hasBookName
                      ? () => _shareSelectedVerses(selectedVerses, bookName)
                      : null,
                ),
                _VerseActionButton(
                  icon: Icons.menu_book_outlined,
                  label: 'Study',
                  onPressed: () =>
                      _openStudyWorkspace(context, ref, selectedVerses),
                ),
                _VerseActionButton(
                  icon: Icons.highlight_outlined,
                  label: 'Highlight',
                  onPressed: () =>
                      _highlightSelectedVerses(context, ref, selectedVerses),
                ),
                IconButton(
                  tooltip: 'Clear selection',
                  onPressed: ref
                      .read(selectedBibleVerseProvider.notifier)
                      .clear,
                  icon: const Icon(Icons.close),
                ),
                const SizedBox(width: 4),
                Text(reference, style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      );
    }

    final reference = BibleSpecificVerseReference(
      versionId: verse.versionId,
      bookId: verse.bookId,
      chapterNumber: verse.chapterNumber,
      verseNumber: verse.verseNumber,
    );

    final bookmarkAsync = ref.watch(bibleVerseBookmarkProvider(reference));

    final favoriteAsync = ref.watch(bibleVerseFavoriteProvider(reference));

    final isBookmarked = bookmarkAsync.maybeWhen(
      data: (bookmark) => bookmark != null,
      orElse: () => false,
    );

    final isFavorite = favoriteAsync.maybeWhen(
      data: (favorite) => favorite,
      orElse: () => false,
    );

    return Material(
      elevation: 1,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _VerseActionButton(
                icon: Icons.copy_outlined,
                label: 'Copy',
                onPressed: hasBookName
                    ? () => _copyVerse(context, verse, bookName)
                    : null,
              ),
              _VerseActionButton(
                icon: Icons.share_outlined,
                label: 'Share',
                onPressed: hasBookName
                    ? () => _shareVerse(context, verse, bookName)
                    : null,
              ),
              _VerseActionButton(
                icon: Icons.highlight_outlined,
                label: 'Highlight',
                onPressed: () =>
                    _highlightSelectedVerses(context, ref, selectedVerses),
              ),
              _VerseActionButton(
                icon: isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                label: isBookmarked ? 'Bookmarked' : 'Bookmark',
                onPressed: () =>
                    _toggleBookmark(context, ref, verse, isBookmarked),
              ),
              _VerseActionButton(
                icon: isFavorite ? Icons.favorite : Icons.favorite_border,
                label: isFavorite ? 'Favorite' : 'Favorite',
                onPressed: () =>
                    _toggleFavorite(context, ref, verse, isFavorite),
              ),
              _VerseActionButton(
                icon: Icons.comment_outlined,
                label: 'Comment',
                onPressed: () => _openComments(context, ref, verse),
              ),
              _VerseActionButton(
                icon: Icons.link,
                label: 'References',
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => VerseLinksSheet(verse: verse),
                ),
              ),
              _VerseActionButton(
                icon: Icons.note_alt_outlined,
                label: 'Note',
                onPressed: () => _openNoteEditor(context, ref, verse),
              ),
              _VerseActionButton(
                icon: Icons.menu_book_outlined,
                label: 'Study',
                onPressed: () =>
                    _openStudyWorkspace(context, ref, selectedVerses),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: () {
                  ref.read(selectedBibleVerseProvider.notifier).clear();
                },
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copyVerse(
    BuildContext context,
    BibleVerse verse,
    String bookName,
  ) async {
    final reference = _formatReference(verse, bookName: bookName);

    final text = _formatVerseText(verse, bookName: bookName);

    await Clipboard.setData(ClipboardData(text: text));

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$reference copied to clipboard.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareVerse(
    BuildContext context,
    BibleVerse verse,
    String bookName,
  ) async {
    final reference = _formatReference(verse, bookName: bookName);

    final text = _formatVerseText(verse, bookName: bookName);

    await SharePlus.instance.share(ShareParams(text: text, subject: reference));
  }

  Future<void> _copySelectedVerses(
    BuildContext context,
    List<BibleVerse> verses,
    String bookName,
  ) async {
    final ordered = [
      ...verses,
    ]..sort((first, second) => first.verseNumber.compareTo(second.verseNumber));
    final reference = _formatSelectionReference(ordered, bookName: bookName);
    final text = ordered
        .map(
          (verse) =>
              '${_formatReference(verse, bookName: bookName)}\n${verse.text}',
        )
        .join('\n\n');

    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$reference copied to clipboard.')));
  }

  Future<void> _shareSelectedVerses(
    List<BibleVerse> verses,
    String bookName,
  ) async {
    final ordered = [
      ...verses,
    ]..sort((first, second) => first.verseNumber.compareTo(second.verseNumber));
    final reference = _formatSelectionReference(ordered, bookName: bookName);
    final text = ordered
        .map(
          (verse) =>
              '${_formatReference(verse, bookName: bookName)}\n${verse.text}',
        )
        .join('\n\n');

    await SharePlus.instance.share(ShareParams(text: text, subject: reference));
  }

  Future<void> _highlightSelectedVerses(
    BuildContext context,
    WidgetRef ref,
    List<BibleVerse> verses,
  ) async {
    final colorName = await HighlightColorSheet.show(context);
    if (colorName == null || !context.mounted || verses.isEmpty) return;

    final repository = ref.read(savedRepositoryProvider);
    for (final verse in verses) {
      final text = verse.text.trim();
      if (text.isEmpty) continue;
      await repository.removeHighlightsForVerse(
        versionId: verse.versionId,
        bookId: verse.bookId,
        chapterNumber: verse.chapterNumber,
        verseNumber: verse.verseNumber,
      );
      await repository.addHighlight(
        versionId: verse.versionId,
        bookId: verse.bookId,
        chapterId: verse.chapterId,
        chapterNumber: verse.chapterNumber,
        verseNumber: verse.verseNumber,
        startOffset: 0,
        endOffset: verse.text.length,
        selectedText: verse.text,
        color: 'marker|$colorName',
      );
      _refreshSavedState(ref, verse);
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Applied $colorName highlight to ${verses.length} ${verses.length == 1 ? 'verse' : 'verses'}.',
        ),
      ),
    );
  }

  Future<void> _toggleBookmark(
    BuildContext context,
    WidgetRef ref,
    BibleVerse verse,
    bool isBookmarked,
  ) async {
    final repository = ref.read(savedRepositoryProvider);

    if (isBookmarked) {
      await repository.removeBookmarksForVerse(
        versionId: verse.versionId,
        bookId: verse.bookId,
        chapterNumber: verse.chapterNumber,
        verseNumber: verse.verseNumber,
      );
    } else {
      await repository.addBookmark(
        versionId: verse.versionId,
        bookId: verse.bookId,
        chapterId: verse.chapterId,
        chapterNumber: verse.chapterNumber,
        verseNumber: verse.verseNumber,
      );
    }

    _refreshSavedState(ref, verse);

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isBookmarked ? 'Bookmark removed.' : 'Verse bookmarked.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    WidgetRef ref,
    BibleVerse verse,
    bool isFavorite,
  ) async {
    final repository = ref.read(savedRepositoryProvider);

    await repository.toggleFavorite(
      versionId: verse.versionId,
      bookId: verse.bookId,
      chapterId: verse.chapterId,
      chapterNumber: verse.chapterNumber,
      verseNumber: verse.verseNumber,
    );

    _refreshSavedState(ref, verse);

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite ? 'Removed from favorites.' : 'Added to favorites.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openStudyWorkspace(
    BuildContext context,
    WidgetRef ref,
    List<BibleVerse> verses,
  ) async {
    if (verses.isEmpty) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Bible Study',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              const Text('Choose what you would like to do.'),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.library_books_outlined),
                title: const Text('Open Study Workspace'),
                subtitle: const Text(
                  'Manage studies, verses, observations and research.',
                ),
                onTap: () => Navigator.of(sheetContext).pop('workspace'),
              ),
              ListTile(
                leading: const Icon(Icons.playlist_add_outlined),
                title: Text(
                  verses.length == 1
                      ? 'Add This Verse to a Study'
                      : 'Add These Verses to a Study',
                ),
                subtitle: const Text(
                  'Save the selected verse in one of your studies.',
                ),
                onTap: () => Navigator.of(sheetContext).pop('add_verse'),
              ),
            ],
          ),
        ),
      ),
    );

    if (choice == null || !context.mounted) return;

    if (choice == 'workspace') {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const StudyWorkspaceScreen()),
      );
      return;
    }

    if (choice != 'add_verse') return;

    await _addVersesToStudy(context, ref, verses);
  }

  Future<void> _addVersesToStudy(
    BuildContext context,
    WidgetRef ref,
    List<BibleVerse> verses,
  ) async {
    if (verses.isEmpty) return;
    final verse = verses.first;
    final repository = ref.read(studyWorkspaceRepositoryProvider);
    final bookAsync = ref.read(currentBibleBookProvider);
    final versionsAsync = ref.read(bibleVersionsProvider);

    final bookName = bookAsync.maybeWhen(
      data: (book) {
        if (book == null) return 'Scripture';
        final useSwahili = versionsAsync.maybeWhen(
          data: (versions) => versions.any(
            (item) =>
                item.id == verse.versionId && item.code.toUpperCase() == 'SWA',
          ),
          orElse: () => false,
        );
        return useSwahili ? book.swahiliName : book.englishName;
      },
      orElse: () => 'Scripture',
    );
    final translationName = versionsAsync.maybeWhen(
      data: (versions) {
        for (final version in versions) {
          if (version.id == verse.versionId) {
            return '${version.name} (${version.code})';
          }
        }
        return 'Version ${verse.versionId}';
      },
      orElse: () => 'Version ${verse.versionId}',
    );

    try {
      final studies = await repository.getAllStudies();
      if (!context.mounted) return;

      final selectedStudyId = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (sheetContext) {
          return _StudyPickerSheet(
            studies: studies,
            reference: verses
                .map(
                  (item) =>
                      '$bookName ${item.chapterNumber}:${item.verseNumber}',
                )
                .join(', '),
            verseText: verses.map((item) => item.text).join('\n'),
            onCreateStudy: (title) async {
              return repository.createStudy(title: title);
            },
          );
        },
      );

      if (selectedStudyId == null || !context.mounted) return;

      // A verse in another translation is a separate entry, but duplicates
      // of the same verse in the same translation are prevented.
      final existingVerses = await repository.getStudyVerses(selectedStudyId);
      if (!context.mounted) return;

      var added = 0;
      for (final selected in verses) {
        final alreadyAdded = existingVerses.any(
          (item) =>
              item.versionId == selected.versionId &&
              item.bookId == selected.bookId &&
              item.chapterNumber == selected.chapterNumber &&
              item.verseNumber == selected.verseNumber,
        );
        if (alreadyAdded) continue;
        final selectedBook = await ref.read(
          bibleBookProvider(selected.bookId).future,
        );
        await repository.addStudyVerse(
          studyId: selectedStudyId,
          versionId: selected.versionId,
          bookId: selected.bookId,
          chapterId: selected.chapterId,
          chapterNumber: selected.chapterNumber,
          verseNumber: selected.verseNumber,
          bookName: selectedBook == null
              ? bookName
              : versionsAsync.maybeWhen(
                  data: (versions) {
                    final useSwahili = versions.any(
                      (item) =>
                          item.id == selected.versionId &&
                          item.code.toUpperCase() == 'SWA',
                    );
                    return useSwahili
                        ? selectedBook.swahiliName
                        : selectedBook.englishName;
                  },
                  orElse: () => selectedBook.englishName,
                ),
          translationName: versionsAsync.maybeWhen(
            data: (versions) {
              for (final selectedVersion in versions) {
                if (selectedVersion.id != selected.versionId) continue;
                return '${selectedVersion.name} (${selectedVersion.code})';
              }
              return 'Version ${selected.versionId}';
            },
            orElse: () => translationName,
          ),
          verseText: selected.text,
        );
        added++;
      }

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$added of ${verses.length} verses added to study.'),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to add verse to study: $error')),
      );
    }
  }

  Future<void> _openComments(
    BuildContext context,
    WidgetRef ref,
    BibleVerse verse,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return _VerseCommentsSheet(verse: verse);
      },
    );
  }

  Future<void> _openNoteEditor(
    BuildContext context,
    WidgetRef ref,
    BibleVerse verse,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return _VerseNotesSheet(verse: verse);
      },
    );
  }

  void _refreshSavedState(WidgetRef ref, BibleVerse verse) {
    final reference = BibleSpecificVerseReference(
      versionId: verse.versionId,
      bookId: verse.bookId,
      chapterNumber: verse.chapterNumber,
      verseNumber: verse.verseNumber,
    );

    ref.invalidate(bibleVerseBookmarkProvider(reference));
    ref.invalidate(bibleVerseFavoriteProvider(reference));
    ref.invalidate(bibleVerseHighlightsProvider(reference));

    ref.invalidate(bookmarksProvider);
    ref.invalidate(favoritesProvider);
    ref.invalidate(highlightsProvider);
  }

  static String _formatReference(BibleVerse verse, {required String bookName}) {
    return '$bookName ${verse.chapterNumber}:${verse.verseNumber}';
  }

  static String _formatSelectionReference(
    List<BibleVerse> verses, {
    required String bookName,
  }) {
    if (verses.isEmpty) return bookName;
    final ordered = [
      ...verses,
    ]..sort((first, second) => first.verseNumber.compareTo(second.verseNumber));
    final first = ordered.first;
    final last = ordered.last;
    final areContiguous =
        ordered.length == last.verseNumber - first.verseNumber + 1;
    final verseRange = areContiguous
        ? first.verseNumber == last.verseNumber
              ? '${first.verseNumber}'
              : '${first.verseNumber}-${last.verseNumber}'
        : ordered.map((verse) => verse.verseNumber).join(', ');

    return '$bookName ${first.chapterNumber}:$verseRange';
  }

  static String _formatVerseText(BibleVerse verse, {required String bookName}) {
    final reference = _formatReference(verse, bookName: bookName);

    return '$reference\n${verse.text}';
  }
}

// ---------------------------------------------------------------------------
// Study picker / create-study sheet
// ---------------------------------------------------------------------------

class _StudyPickerSheet extends StatefulWidget {
  const _StudyPickerSheet({
    required this.studies,
    required this.reference,
    required this.verseText,
    required this.onCreateStudy,
  });

  final List<dynamic> studies;
  final String reference;
  final String verseText;
  final Future<int> Function(String title) onCreateStudy;

  @override
  State<_StudyPickerSheet> createState() => _StudyPickerSheetState();
}

class _StudyPickerSheetState extends State<_StudyPickerSheet> {
  bool _creating = false;

  Future<void> _createStudy() async {
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Create study'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Study title',
            hintText: 'e.g. Faith and Prayer',
          ),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              Navigator.of(dialogContext).pop(value.trim());
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) {
                Navigator.of(dialogContext).pop(value);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (title == null || title.trim().isEmpty || !mounted) return;
    setState(() => _creating = true);
    try {
      final id = await widget.onCreateStudy(title.trim());
      if (mounted) Navigator.of(context).pop(id);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add to Study', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            widget.reference,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(widget.verseText, maxLines: 4, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 12),
          if (widget.studies.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No studies yet. Create one to collect this verse.'),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.studies.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final study = widget.studies[index];
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Text(study.title as String),
                    trailing: const Icon(Icons.add_circle_outline),
                    onTap: _creating
                        ? null
                        : () => Navigator.of(context).pop(study.id as int),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _creating ? null : _createStudy,
              icon: _creating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add),
              label: const Text('Create New Study'),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verse action button
// ---------------------------------------------------------------------------

class _VerseActionButton extends StatelessWidget {
  const _VerseActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 19),
        label: Text(label),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verse comments
// ---------------------------------------------------------------------------

class _VerseCommentsSheet extends ConsumerStatefulWidget {
  const _VerseCommentsSheet({required this.verse});

  final BibleVerse verse;

  @override
  ConsumerState<_VerseCommentsSheet> createState() =>
      _VerseCommentsSheetState();
}

class _VerseCommentsSheetState extends ConsumerState<_VerseCommentsSheet> {
  final TextEditingController _controller = TextEditingController();

  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(notesRepositoryProvider);
    final bookAsync = ref.watch(bibleBookProvider(widget.verse.bookId));
    final versionsAsync = ref.watch(bibleVersionsProvider);
    final useSwahiliName = versionsAsync.maybeWhen(
      data: (versions) => versions.any(
        (version) =>
            version.id == widget.verse.versionId &&
            version.code.toUpperCase() == 'SWA',
      ),
      orElse: () => false,
    );
    final bookName = bookAsync.maybeWhen(
      data: (book) => book == null
          ? 'Scripture'
          : useSwahiliName
          ? book.swahiliName
          : book.englishName,
      orElse: () => 'Scripture',
    );

    return StreamBuilder<List<dynamic>>(
      stream: repository.watchVerseComments(
        versionId: widget.verse.versionId,
        bookId: widget.verse.bookId,
        chapterNumber: widget.verse.chapterNumber,
        verseNumber: widget.verse.verseNumber,
      ),
      builder: (context, snapshot) {
        final comments = snapshot.data ?? const [];

        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Verse Comments',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '$bookName '
                '${widget.verse.chapterNumber}:'
                '${widget.verse.verseNumber}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (comments.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: comments.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final comment = comments[index];

                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(comment.content),
                        subtitle: Text(_formatDate(comment.createdAt)),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'delete') {
                              await repository.deleteVerseComment(comment.id);

                              if (mounted) {
                                setState(() {});
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem<String>(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('No comments for this verse yet.'),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                minLines: 2,
                maxLines: 5,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  labelText: 'Add comment',
                  hintText: 'Write your comment...',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: 'Save comment',
                    onPressed: _saving ? null : _saveComment,
                    icon: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveComment() async {
    final content = _controller.text.trim();

    if (content.isEmpty) {
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final repository = ref.read(notesRepositoryProvider);

      await repository.addVerseComment(
        versionId: widget.verse.versionId,
        bookId: widget.verse.bookId,
        chapterId: widget.verse.chapterId,
        chapterNumber: widget.verse.chapterNumber,
        verseNumber: widget.verse.verseNumber,
        content: content,
      );

      _controller.clear();

      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}

// ---------------------------------------------------------------------------
// Verse notes
// ---------------------------------------------------------------------------

class _VerseNotesSheet extends ConsumerStatefulWidget {
  const _VerseNotesSheet({required this.verse});

  final BibleVerse verse;

  @override
  ConsumerState<_VerseNotesSheet> createState() => _VerseNotesSheetState();
}

class _VerseNotesSheetState extends ConsumerState<_VerseNotesSheet> {
  final TextEditingController _titleController = TextEditingController();

  final TextEditingController _contentController = TextEditingController();

  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(notesRepositoryProvider);
    final bookAsync = ref.watch(bibleBookProvider(widget.verse.bookId));
    final versionsAsync = ref.watch(bibleVersionsProvider);
    final useSwahiliName = versionsAsync.maybeWhen(
      data: (versions) => versions.any(
        (version) =>
            version.id == widget.verse.versionId &&
            version.code.toUpperCase() == 'SWA',
      ),
      orElse: () => false,
    );
    final bookName = bookAsync.maybeWhen(
      data: (book) => book == null
          ? 'Scripture'
          : useSwahiliName
          ? book.swahiliName
          : book.englishName,
      orElse: () => 'Scripture',
    );

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: StreamBuilder<List<dynamic>>(
        stream: repository.watchNotes(),
        builder: (context, snapshot) {
          final notes = (snapshot.data ?? const [])
              .where(
                (note) =>
                    note.versionId == widget.verse.versionId &&
                    note.bookId == widget.verse.bookId &&
                    note.chapterNumber == widget.verse.chapterNumber &&
                    note.verseNumber == widget.verse.verseNumber,
              )
              .toList();

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Verse Notes',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () {
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Text(
                  '$bookName '
                  '${widget.verse.chapterNumber}:'
                  '${widget.verse.verseNumber}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                if (notes.isNotEmpty)
                  ...notes.map(
                    (note) => Card(
                      child: ListTile(
                        title: Text(note.title),
                        subtitle: Text(note.content),
                        trailing: IconButton(
                          tooltip: 'Delete note',
                          onPressed: () async {
                            await repository.deleteNote(note.id);
                          },
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ),
                    ),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('No notes for this verse yet.'),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _contentController,
                  minLines: 3,
                  maxLines: 7,
                  decoration: const InputDecoration(
                    labelText: 'Note',
                    hintText: 'Write your note...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _saveNote,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Saving...' : 'Save Note'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _saveNote() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (content.isEmpty) {
      return;
    }

    setState(() {
      _saving = true;
    });

    try {
      final repository = ref.read(notesRepositoryProvider);

      await repository.addNote(
        title: title.isEmpty ? 'Note' : title,
        content: content,
        versionId: widget.verse.versionId,
        bookId: widget.verse.bookId,
        chapterId: widget.verse.chapterId,
        chapterNumber: widget.verse.chapterNumber,
        verseNumber: widget.verse.verseNumber,
      );

      _titleController.clear();
      _contentController.clear();

      if (mounted) {
        setState(() {});
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Scripture
// ---------------------------------------------------------------------------

class _ScriptureArea extends ConsumerWidget {
  const _ScriptureArea({
    required this.readerState,
    required this.verseKeys,
    required this.onCurrentVerseChanged,
  });

  final BibleReaderState readerState;
  final Map<int, GlobalKey> verseKeys;
  final ValueChanged<int> onCurrentVerseChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Stack(
      children: [
        Positioned.fill(child: _content()),
        if (ref.watch(readingRulerProvider))
          const Positioned.fill(child: ReadingRulerOverlay()),
      ],
    );
  }

  Widget _content() {
    switch (readerState.selection.displayMode) {
      case BibleDisplayMode.kjv:
      case BibleDisplayMode.swahili:
        return _SingleVersionScripture(
          readerState: readerState,
          verseKeys: verseKeys,
          onCurrentVerseChanged: onCurrentVerseChanged,
        );

      case BibleDisplayMode.parallel:
        return _ParallelScripture(
          readerState: readerState,
          verseKeys: verseKeys,
          onCurrentVerseChanged: onCurrentVerseChanged,
        );
    }
  }
}

// ---------------------------------------------------------------------------
// Single version Scripture
// ---------------------------------------------------------------------------

class _SingleVersionScripture extends ConsumerWidget {
  const _SingleVersionScripture({
    required this.readerState,
    required this.verseKeys,
    required this.onCurrentVerseChanged,
  });

  final BibleReaderState readerState;
  final Map<int, GlobalKey> verseKeys;
  final ValueChanged<int> onCurrentVerseChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versesAsync = ref.watch(currentBibleVersesProvider);
    final bookAsync = ref.watch(currentBibleBookProvider);
    final versionsAsync = ref.watch(bibleVersionsProvider);
    final useSwahiliName = versionsAsync.maybeWhen(
      data: (versions) => versions.any(
        (version) =>
            version.id == readerState.selection.versionId &&
            version.code.toUpperCase() == 'SWA',
      ),
      orElse: () => false,
    );
    final bookName = bookAsync.maybeWhen(
      data: (book) => book == null
          ? 'Bible'
          : useSwahiliName
          ? book.swahiliName
          : book.englishName,
      orElse: () => 'Bible',
    );

    return versesAsync.when(
      loading: () => const _ReaderLoading(),
      error: (error, stackTrace) => _ReaderError(
        error: error,
        onRetry: () {
          ref.invalidate(currentBibleVersesProvider);
        },
      ),
      data: (verses) {
        if (verses.isEmpty) {
          return const Center(
            child: Text('No Scripture found for this chapter.'),
          );
        }

        return _VerseList(
          verses: verses,
          bookName: bookName,
          verseKeys: verseKeys,
          onCurrentVerseChanged: onCurrentVerseChanged,
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Verse list
// ---------------------------------------------------------------------------

class _VerseList extends ConsumerStatefulWidget {
  const _VerseList({
    required this.verses,
    required this.bookName,
    required this.verseKeys,
    required this.onCurrentVerseChanged,
  });

  final List<BibleVerse> verses;
  final String bookName;
  final Map<int, GlobalKey> verseKeys;
  final ValueChanged<int> onCurrentVerseChanged;

  @override
  ConsumerState<_VerseList> createState() => _VerseListState();
}

class _VerseListState extends ConsumerState<_VerseList> {
  late final ScrollController _scrollController;
  bool _verseUpdateScheduled = false;
  int? _lastVisibleVerse;

  @override
  void didUpdateWidget(covariant _VerseList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.verses.isEmpty || widget.verses.isEmpty) return;
    final old = oldWidget.verses.first;
    final current = widget.verses.first;
    if (old.versionId != current.versionId ||
        old.bookId != current.bookId ||
        old.chapterNumber != current.chapterNumber) {
      _lastVisibleVerse = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ref.read(bibleReaderTargetProvider) == null &&
            _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
        _updateCurrentVerse();
      });
    }
  }

  @override
  void initState() {
    super.initState();

    _scrollController = ScrollController();
    _scrollController.addListener(_scheduleVerseUpdate);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateCurrentVerse());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyForVerse(int verseNumber) {
    return widget.verseKeys.putIfAbsent(verseNumber, GlobalKey.new);
  }

  void _scheduleVerseUpdate() {
    if (_verseUpdateScheduled) return;
    _verseUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _verseUpdateScheduled = false;
      if (mounted) _updateCurrentVerse();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _updateCurrentVerse() {
    if (!mounted) return;
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    int? firstVisibleVerse;
    var firstVisibleTop = double.infinity;

    for (final entry in widget.verseKeys.entries) {
      final verseContext = entry.value.currentContext;
      final renderObject = verseContext?.findRenderObject();
      if (renderObject is! RenderBox ||
          !renderObject.attached ||
          !renderObject.hasSize) {
        continue;
      }
      final reveal = RenderAbstractViewport.of(renderObject)
          .getOffsetToReveal(renderObject, 0);
      final top = reveal.offset - position.pixels;
      final bottom = top + renderObject.size.height;
      if (bottom > 0 &&
          top < position.viewportDimension &&
          top < firstVisibleTop) {
        firstVisibleTop = top;
        firstVisibleVerse = entry.key;
      }
    }

    if (firstVisibleVerse != null && firstVisibleVerse != _lastVisibleVerse) {
      _lastVisibleVerse = firstVisibleVerse;
      widget.onCurrentVerseChanged(firstVisibleVerse);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final selectedVerses = ref.watch(selectedBibleVerseProvider);

    return Scrollbar(
      controller: _scrollController,
      thumbVisibility: true,
      child: ListView.builder(
        controller: _scrollController,
        // Build the whole chapter only while resolving an exact verse link.
        scrollCacheExtent: ScrollCacheExtent.pixels(
          ref.watch(bibleReaderTargetProvider) == null ? 600 : 100000,
        ),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        itemCount: widget.verses.length,
        itemBuilder: (context, index) {
          final verse = widget.verses[index];

          final isSelected = selectedVerses.any((item) => item.id == verse.id);

          final reference = BibleSpecificVerseReference(
            versionId: verse.versionId,
            bookId: verse.bookId,
            chapterNumber: verse.chapterNumber,
            verseNumber: verse.verseNumber,
          );

          final bookmarkAsync = ref.watch(
            bibleVerseBookmarkProvider(reference),
          );

          final favoriteAsync = ref.watch(
            bibleVerseFavoriteProvider(reference),
          );

          final isBookmarked = bookmarkAsync.maybeWhen(
            data: (bookmark) => bookmark != null,
            orElse: () => false,
          );

          final isFavorite = favoriteAsync.maybeWhen(
            data: (favorite) => favorite,
            orElse: () => false,
          );

          return Padding(
            key: _keyForVerse(verse.verseNumber),
            padding: const EdgeInsets.only(bottom: 7),
            child: _VerseSelectionContainer(
              verse: verse,
              bookName: widget.bookName,
              theme: theme,
              isSelected: isSelected,
              isBookmarked: isBookmarked,
              isFavorite: isFavorite,
              ref: ref,
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Individual verse container
// ---------------------------------------------------------------------------

class _VerseSelectionContainer extends StatelessWidget {
  const _VerseSelectionContainer({
    required this.verse,
    required this.bookName,
    required this.theme,
    required this.isSelected,
    required this.isBookmarked,
    required this.isFavorite,
    required this.ref,
  });

  final BibleVerse verse;
  final String bookName;
  final ThemeData theme;
  final bool isSelected;
  final bool isBookmarked;
  final bool isFavorite;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        ref.read(selectedBibleVerseProvider.notifier).toggle(verse);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.10)
              : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableHighlightedVerse(
              verse: verse,
              bookName: bookName,
              redLetterRanges: verse.versionId == 1
                  ? kjvRedLetterRangesFor(
                      verse.bookId,
                      verse.chapterNumber,
                      verse.verseNumber,
                    )
                  : const [],
              baseStyle:
                  theme.textTheme.bodyLarge?.copyWith(
                    height: 1.58,
                    letterSpacing: 0,
                  ) ??
                  const TextStyle(height: 1.58, letterSpacing: 0),
            ),
            _VerseStudyIndicators(
              verse: verse,
              isBookmarked: isBookmarked,
              isFavorite: isFavorite,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Verse study indicators
// ---------------------------------------------------------------------------

class _VerseStudyIndicators extends ConsumerWidget {
  const _VerseStudyIndicators({
    required this.verse,
    required this.isBookmarked,
    required this.isFavorite,
  });

  final BibleVerse verse;
  final bool isBookmarked;
  final bool isFavorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(notesRepositoryProvider);

    final commentsStream = repository.watchVerseComments(
      versionId: verse.versionId,
      bookId: verse.bookId,
      chapterNumber: verse.chapterNumber,
      verseNumber: verse.verseNumber,
    );

    final notesStream = repository.watchNotesForReference(
      versionId: verse.versionId,
      bookId: verse.bookId,
      chapterNumber: verse.chapterNumber,
      verseNumber: verse.verseNumber,
    );

    return StreamBuilder<List<dynamic>>(
      stream: commentsStream,
      builder: (context, commentsSnapshot) {
        final comments = commentsSnapshot.data ?? const <dynamic>[];
        final commentCount = comments.length;

        return StreamBuilder<List<dynamic>>(
          stream: notesStream,
          builder: (context, notesSnapshot) {
            final notes = notesSnapshot.data ?? const <dynamic>[];
            final noteCount = notes.length;

            final hasIndicators =
                isBookmarked || isFavorite || commentCount > 0 || noteCount > 0;

            if (!hasIndicators) {
              return const SizedBox(height: 2);
            }

            return Padding(
              padding: const EdgeInsets.only(left: 2, right: 2, bottom: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 3,
                    children: [
                      if (isBookmarked)
                        _StudyIndicator(
                          icon: Icons.bookmark,
                          label: 'Bookmark',
                        ),
                      if (isFavorite)
                        _StudyIndicator(
                          icon: Icons.favorite,
                          label: 'Favorite',
                        ),
                      if (commentCount > 0)
                        _StudyIndicator(
                          icon: Icons.comment_outlined,
                          label: commentCount == 1
                              ? '1 comment'
                              : '$commentCount comments',
                        ),
                      if (noteCount > 0)
                        _StudyIndicator(
                          icon: Icons.note_alt_outlined,
                          label: noteCount == 1 ? '1 note' : '$noteCount notes',
                        ),
                    ],
                  ),
                  if (commentCount > 0 || noteCount > 0)
                    Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: ExpansionTile(
                        key: PageStorageKey<String>(
                          'verse-annotations-${verse.id}',
                        ),
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(
                          left: 30,
                          right: 8,
                          bottom: 8,
                        ),
                        dense: true,
                        minTileHeight: 32,
                        leading: Icon(
                          Icons.notes_rounded,
                          size: 17,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(
                          'Show ${[if (noteCount > 0) '$noteCount note${noteCount == 1 ? '' : 's'}', if (commentCount > 0) '$commentCount comment${commentCount == 1 ? '' : 's'}'].join(' · ')}',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        children: [
                          for (final note in notes)
                            _InlineAnnotationPreview(
                              icon: Icons.note_alt_outlined,
                              label: note.title.toString().trim().isEmpty
                                  ? 'Note'
                                  : note.title.toString(),
                              text: note.content.toString(),
                            ),
                          for (final comment in comments)
                            _InlineAnnotationPreview(
                              icon: Icons.comment_outlined,
                              label: 'Comment',
                              text: comment.content.toString(),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _InlineAnnotationPreview extends StatelessWidget {
  const _InlineAnnotationPreview({
    required this.icon,
    required this.label,
    required this.text,
  });

  final IconData icon;
  final String label;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelSmall),
              Text(text, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    ),
  );
}

class _StudyIndicator extends StatelessWidget {
  const _StudyIndicator({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return Tooltip(
      message: label,
      child: Icon(icon, size: 16, color: color),
    );
  }
}

// ---------------------------------------------------------------------------
// Parallel Scripture
// ---------------------------------------------------------------------------

class _ParallelScripture extends ConsumerStatefulWidget {
  const _ParallelScripture({
    required this.readerState,
    required this.verseKeys,
    required this.onCurrentVerseChanged,
  });

  final BibleReaderState readerState;
  final Map<int, GlobalKey> verseKeys;
  final ValueChanged<int> onCurrentVerseChanged;

  @override
  ConsumerState<_ParallelScripture> createState() => _ParallelScriptureState();
}

class _ParallelScriptureState extends ConsumerState<_ParallelScripture> {
  late final ScrollController _scrollController;
  bool _verseUpdateScheduled = false;
  int? _lastVisibleVerse;

  @override
  void didUpdateWidget(covariant _ParallelScripture oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.readerState.selection;
    final current = widget.readerState.selection;
    if (old.bookId != current.bookId ||
        old.chapterNumber != current.chapterNumber ||
        old.versionId != current.versionId) {
      _lastVisibleVerse = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (ref.read(bibleReaderTargetProvider) == null &&
            _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
        _updateCurrentVerse();
      });
    }
  }

  @override
  void initState() {
    super.initState();

    _scrollController = ScrollController();
    _scrollController.addListener(_scheduleVerseUpdate);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateCurrentVerse());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  GlobalKey _keyForVerse(int verseNumber) {
    return widget.verseKeys.putIfAbsent(verseNumber, GlobalKey.new);
  }

  void _scheduleVerseUpdate() {
    if (_verseUpdateScheduled) return;
    _verseUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _verseUpdateScheduled = false;
      if (mounted) _updateCurrentVerse();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _updateCurrentVerse() {
    if (!mounted) return;
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    int? firstVisibleVerse;
    var firstVisibleTop = double.infinity;

    for (final entry in widget.verseKeys.entries) {
      final verseContext = entry.value.currentContext;
      final renderObject = verseContext?.findRenderObject();
      if (renderObject is! RenderBox ||
          !renderObject.attached ||
          !renderObject.hasSize) {
        continue;
      }
      final reveal = RenderAbstractViewport.of(renderObject)
          .getOffsetToReveal(renderObject, 0);
      final top = reveal.offset - position.pixels;
      final bottom = top + renderObject.size.height;
      if (bottom > 0 &&
          top < position.viewportDimension &&
          top < firstVisibleTop) {
        firstVisibleTop = top;
        firstVisibleVerse = entry.key;
      }
    }

    if (firstVisibleVerse != null && firstVisibleVerse != _lastVisibleVerse) {
      _lastVisibleVerse = firstVisibleVerse;
      widget.onCurrentVerseChanged(firstVisibleVerse);
    }
  }

  @override
  Widget build(BuildContext context) {
    final versesAsync = ref.watch(currentParallelBibleVersesProvider);
    final versionsAsync = ref.watch(bibleVersionsProvider);
    final bookAsync = ref.watch(currentBibleBookProvider);

    final bookName = bookAsync.maybeWhen(
      data: (book) => book?.englishName ?? 'Bible',
      orElse: () => 'Bible',
    );

    return versesAsync.when(
      loading: () => const _ReaderLoading(),
      error: (error, stackTrace) => _ReaderError(
        error: error,
        onRetry: () {
          ref.invalidate(currentParallelBibleVersesProvider);
        },
      ),
      data: (verses) {
        if (verses.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Parallel translations are unavailable for this passage.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final versions = versionsAsync.maybeWhen(
          data: (available) => available,
          orElse: () => const [],
        );
        final defaultIds = [
          for (final code in const ['KJV', 'SWA'])
            for (final version in versions)
              if (version.code == code) version.id,
        ];
        final selectedIds = ref.watch(parallelVersionSelectionProvider);
        final pair = selectedIds.length == 2 ? selectedIds : defaultIds;
        if (pair.length != 2) {
          return const Center(
            child: Text('Choose two available translations to compare.'),
          );
        }
        final firstByVerse = <int, BibleVerse>{
          for (final verse in verses)
            if (verse.versionId == pair[0]) verse.verseNumber: verse,
        };
        final secondByVerse = <int, BibleVerse>{
          for (final verse in verses)
            if (verse.versionId == pair[1]) verse.verseNumber: verse,
        };
        final labels = {for (final v in versions) v.id: v.code};
        final localizedBookNames = <int, String>{};
        final currentBook = bookAsync.maybeWhen(
          data: (book) => book,
          orElse: () => null,
        );
        if (currentBook != null) {
          for (final version in versions) {
            localizedBookNames[version.id] = version.code.toUpperCase() == 'SWA'
                ? currentBook.swahiliName
                : currentBook.englishName;
          }
        }
        final verseNumbers = <int>{
          ...firstByVerse.keys,
          ...secondByVerse.keys,
        }.toList()..sort();

        return Scrollbar(
          controller: _scrollController,
          thumbVisibility: true,
          child: ListView.builder(
            controller: _scrollController,
            scrollCacheExtent: ScrollCacheExtent.pixels(
              ref.watch(bibleReaderTargetProvider) == null ? 600 : 100000,
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
            itemCount: verseNumbers.length,
            itemBuilder: (context, index) {
              final verseNumber = verseNumbers[index];
              final firstVerse = firstByVerse[verseNumber];
              final secondVerse = secondByVerse[verseNumber];

              return Padding(
                key: _keyForVerse(verseNumber),
                padding: const EdgeInsets.only(bottom: 14),
                child: _ParallelVerse(
                  firstVerse: firstVerse,
                  secondVerse: secondVerse,
                  firstLabel: labels[pair[0]] ?? 'Translation 1',
                  secondLabel: labels[pair[1]] ?? 'Translation 2',
                  firstBookName: localizedBookNames[pair[0]] ?? bookName,
                  secondBookName: localizedBookNames[pair[1]] ?? bookName,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Parallel verse
// ---------------------------------------------------------------------------

class _ParallelVerse extends StatelessWidget {
  const _ParallelVerse({
    required this.firstVerse,
    required this.secondVerse,
    required this.firstLabel,
    required this.secondLabel,
    required this.firstBookName,
    required this.secondBookName,
  });

  final BibleVerse? firstVerse;
  final BibleVerse? secondVerse;
  final String firstLabel;
  final String secondLabel;
  final String firstBookName;
  final String secondBookName;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= 820 &&
            firstVerse != null &&
            secondVerse != null;
        if (wide) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ParallelText(
                      label: firstLabel,
                      verse: firstVerse!,
                      bookName: firstBookName,
                    ),
                  ),
                  Container(
                    width: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    color: Theme.of(context).dividerColor,
                  ),
                  Expanded(
                    child: _ParallelText(
                      label: secondLabel,
                      verse: secondVerse!,
                      bookName: secondBookName,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (firstVerse != null)
              _ParallelText(
                label: firstLabel,
                verse: firstVerse!,
                bookName: firstBookName,
              ),
            if (secondVerse != null) ...[
              const SizedBox(height: 6),
              _ParallelText(
                label: secondLabel,
                verse: secondVerse!,
                bookName: secondBookName,
              ),
            ],
            const SizedBox(height: 4),
            Divider(color: Theme.of(context).dividerColor),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Parallel text
// ---------------------------------------------------------------------------

class _ParallelText extends ConsumerWidget {
  const _ParallelText({
    required this.label,
    required this.verse,
    required this.bookName,
  });

  final String label;
  final BibleVerse verse;
  final String bookName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final selectedVerses = ref.watch(selectedBibleVerseProvider);

    final isSelected = selectedVerses.any((item) => item.id == verse.id);

    final reference = BibleSpecificVerseReference(
      versionId: verse.versionId,
      bookId: verse.bookId,
      chapterNumber: verse.chapterNumber,
      verseNumber: verse.verseNumber,
    );

    final bookmarkAsync = ref.watch(bibleVerseBookmarkProvider(reference));

    final favoriteAsync = ref.watch(bibleVerseFavoriteProvider(reference));

    final isBookmarked = bookmarkAsync.maybeWhen(
      data: (bookmark) => bookmark != null,
      orElse: () => false,
    );

    final isFavorite = favoriteAsync.maybeWhen(
      data: (favorite) => favorite,
      orElse: () => false,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        ref.read(selectedBibleVerseProvider.notifier).toggle(verse);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withValues(alpha: 0.10)
              : null,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _VerseStudyIndicators(
              verse: verse,
              isBookmarked: isBookmarked,
              isFavorite: isFavorite,
            ),
            SelectableHighlightedVerse(
              verse: verse,
              bookName: bookName,
              label: label,
              redLetterRanges: verse.versionId == 1
                  ? kjvRedLetterRangesFor(
                      verse.bookId,
                      verse.chapterNumber,
                      verse.verseNumber,
                    )
                  : const [],
              baseStyle:
                  theme.textTheme.bodyLarge?.copyWith(height: 1.58) ??
                  const TextStyle(height: 1.58),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Wide book panel
// ---------------------------------------------------------------------------

class _WideBookPanel extends ConsumerWidget {
  const _WideBookPanel({required this.readerState});

  final BibleReaderState readerState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(bibleBooksProvider);
    final versionsAsync = ref.watch(bibleVersionsProvider);
    final useSwahiliNames = versionsAsync.maybeWhen(
      data: (versions) => versions.any(
        (version) =>
            version.id == readerState.selection.versionId &&
            version.code.toUpperCase() == 'SWA',
      ),
      orElse: () => false,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  useSwahiliNames ? 'Vitabu' : 'Books',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Open References',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => BibleReferenceSelectorScreen(
                        initialBookId: readerState.selection.bookId,
                        initialChapterNumber:
                            readerState.selection.chapterNumber,
                        initialVersionId: readerState.selection.versionId,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.grid_view_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: booksAsync.when(
            loading: () => const _ReaderLoading(),
            error: (error, stackTrace) => _ReaderError(
              error: error,
              onRetry: () {
                ref.invalidate(bibleBooksProvider);
              },
            ),
            data: (books) {
              return ListView.builder(
                itemCount: books.length,
                itemBuilder: (context, index) {
                  final book = books[index];

                  final selected = book.id == readerState.selection.bookId;

                  return ListTile(
                    dense: true,
                    selected: selected,
                    leading: SizedBox(
                      width: 26,
                      child: Text(
                        '${book.canonicalNumber}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    title: Text(
                      useSwahiliNames ? book.swahiliName : book.englishName,
                    ),
                    onTap: () {
                      ref
                          .read(bibleReaderProvider.notifier)
                          .selectBook(book.id);

                      ref.read(selectedBibleVerseProvider.notifier).clear();
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Loading
// ---------------------------------------------------------------------------

class _ReaderLoading extends StatelessWidget {
  const _ReaderLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

// ---------------------------------------------------------------------------
// Error
// ---------------------------------------------------------------------------

class _ReaderError extends StatelessWidget {
  const _ReaderError({required this.error, required this.onRetry});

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
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(
              'Unable to load Scripture.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(error.toString(), textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
