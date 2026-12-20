import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/database/bible_database/bible_database_service.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../bible/presentation/providers/bible_reader_target.dart';
import '../../../bible/presentation/providers/bible_reader_target_provider.dart';
import '../../data/services/built_in_reading_plan_service.dart';
import '../../domain/models/reading_plan.dart';
import '../../domain/models/reading_plan_item.dart';
import '../providers/reading_plan_providers.dart';

class ReadingPlanDetailsScreen extends ConsumerStatefulWidget {
  const ReadingPlanDetailsScreen({required this.planId, super.key});

  final int planId;

  @override
  ConsumerState<ReadingPlanDetailsScreen> createState() =>
      _ReadingPlanDetailsScreenState();
}

class _ReadingPlanDetailsScreenState
    extends ConsumerState<ReadingPlanDetailsScreen> {
  late Future<_ReadingPlanDetailsData> _detailsFuture;

  bool _startingPlan = false;
  final Set<int> _updatingItems = <int>{};

  @override
  void initState() {
    super.initState();
    _detailsFuture = _loadDetails();
  }

  Future<_ReadingPlanDetailsData> _loadDetails() async {
    final repository = ref.read(readingRepositoryProvider);
    final service = ref.read(builtInReadingPlanServiceProvider);

    final plan = await repository.getPlan(widget.planId);

    if (plan == null) {
      throw StateError('The selected reading plan could not be found.');
    }

    final items = await repository.getPlanItems(widget.planId);
    final progress = await service.getProgress(widget.planId);

    final rows = await BibleDatabaseService.instance.database.query('''
      SELECT id, english_name, swahili_name
      FROM books
      ORDER BY canonical_number
    ''');

    final bookNames = <int, String>{};

    for (final row in rows) {
      bookNames[row['id'] as int] = row['english_name'] as String;
    }

    return _ReadingPlanDetailsData(
      plan: plan,
      items: items,
      progress: progress,
      bookNames: bookNames,
    );
  }

  Future<void> _reload() async {
    final future = _loadDetails();

    setState(() {
      _detailsFuture = future;
    });

    await future;
  }

  Future<void> _startOrResumePlan(ReadingPlan plan) async {
    if (_startingPlan) return;

    setState(() {
      _startingPlan = true;
    });

    try {
      final service = ref.read(builtInReadingPlanServiceProvider);

      await service.startOrResumePlan(plan.id);
      await _reload();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${plan.name} is ready for reading.')),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to start the reading plan: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _startingPlan = false;
        });
      }
    }
  }

  Future<void> _toggleCompletion(ReadingPlanItem item) async {
    if (_updatingItems.contains(item.id)) return;

    setState(() {
      _updatingItems.add(item.id);
    });

    try {
      final service = ref.read(builtInReadingPlanServiceProvider);

      await service.setDayCompleted(
        itemId: item.id,
        completed: !item.completed,
      );

      await _reload();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to update reading progress: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _updatingItems.remove(item.id);
        });
      }
    }
  }

  void _openReading(ReadingPlanItem item) {
    ref
        .read(bibleReaderTargetProvider.notifier)
        .setTarget(
          BibleReaderTarget(
            versionId: 1,
            bookId: item.bookId,
            chapterNumber: item.startChapter,
            verseNumber: item.startVerse ?? 1,
          ),
        );

    context.go('/bible');
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reading Plan'),
        actions: [
          IconButton(
            tooltip: 'Refresh reading plan',
            onPressed: () {
              _reload().catchError((Object error) {
                if (!mounted) return;
                // ignore: use_build_context_synchronously
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Unable to refresh the plan: $error')),
                );
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<_ReadingPlanDetailsData>(
        future: _detailsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _ErrorView(
              message: snapshot.error.toString(),
              onRetry: () {
                _reload().catchError((Object _) {});
              },
            );
          }

          final data = snapshot.data;

          if (data == null) {
            return const Center(
              child: Text('Reading plan details are unavailable.'),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 850;

              return SingleChildScrollView(
                padding: EdgeInsets.all(wide ? 28 : 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PlanHeader(data: data),
                        const SizedBox(height: 20),
                        _ProgressOverview(data: data),
                        const SizedBox(height: 28),
                        _ScheduleHeader(
                          itemCount: data.items.length,
                          isActive: data.plan.isActive,
                          hasStarted: data.plan.startDate != null,
                        ),
                        const SizedBox(height: 12),
                        if (data.items.isEmpty)
                          _EmptyScheduleCard(
                            plan: data.plan,
                            isStarting: _startingPlan,
                            onStart: () => _startOrResumePlan(data.plan),
                          )
                        else
                          _ScheduleList(
                            data: data,
                            updatingItems: _updatingItems,
                            onOpenReading: _openReading,
                            onToggleCompletion: _toggleCompletion,
                          ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Plan header
// -----------------------------------------------------------------------------

class _PlanHeader extends StatelessWidget {
  const _PlanHeader({required this.data});

  final _ReadingPlanDetailsData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = data.plan;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.menu_book_rounded,
                    size: 30,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.name,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        plan.description ?? 'A guided Bible reading plan.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InformationChip(
                  icon: Icons.calendar_month_outlined,
                  label: '${data.progress.totalDays} days',
                ),
                if (plan.isActive)
                  const _InformationChip(
                    icon: Icons.play_circle_outline,
                    label: 'Active plan',
                  ),
                if (data.progress.startedDate != null)
                  _InformationChip(
                    icon: Icons.flag_outlined,
                    label: 'Started ${_formatDate(data.progress.startedDate!)}',
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Progress overview
// -----------------------------------------------------------------------------

class _ProgressOverview extends StatelessWidget {
  const _ProgressOverview({required this.data});

  final _ReadingPlanDetailsData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = data.progress;
    final hasStarted = progress.startedDate != null;

    final percentage = progress.completionPercentage.clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your progress',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _ProgressMetric(
                    label: 'Completed',
                    value: '${progress.completedDays}',
                    icon: Icons.check_circle_outline,
                  ),
                ),
                Expanded(
                  child: _ProgressMetric(
                    label: 'Total days',
                    value: '${progress.totalDays}',
                    icon: Icons.calendar_today_outlined,
                  ),
                ),
                Expanded(
                  child: _ProgressMetric(
                    label: 'Completion',
                    value: '${(percentage * 100).round()}%',
                    icon: Icons.trending_up,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            LinearProgressIndicator(
              value: hasStarted ? percentage : 0,
              minHeight: 9,
              borderRadius: BorderRadius.circular(20),
            ),
            const SizedBox(height: 12),
            Text(
              !hasStarted
                  ? 'Start this plan to begin tracking your daily readings.'
                  : progress.completedDays == progress.totalDays &&
                        progress.totalDays > 0
                  ? 'Congratulations! You have completed this reading plan.'
                  : 'Day ${progress.currentDay} of ${progress.totalDays}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (data.plan.endDate != null) ...[
              const SizedBox(height: 8),
              Text(
                'Expected completion: '
                '${_formatDate(data.plan.endDate!)}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Daily schedule
// -----------------------------------------------------------------------------

class _ScheduleHeader extends StatelessWidget {
  const _ScheduleHeader({
    required this.itemCount,
    required this.isActive,
    required this.hasStarted,
  });

  final int itemCount;
  final bool isActive;
  final bool hasStarted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Daily readings',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                itemCount == 0
                    ? 'Your daily schedule will appear here.'
                    : '$itemCount daily assignments',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (hasStarted && !isActive)
          const Chip(
            label: Text('Paused'),
            avatar: Icon(Icons.pause_circle_outline, size: 18),
          ),
      ],
    );
  }
}

class _EmptyScheduleCard extends StatelessWidget {
  const _EmptyScheduleCard({
    required this.plan,
    required this.isStarting,
    required this.onStart,
  });

  final ReadingPlan plan;
  final bool isStarting;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.calendar_month_outlined,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              'Your reading schedule is ready to be created.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Starting ${plan.name} will generate daily assignments '
              'from the Bible database and save them on this device.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isStarting ? null : onStart,
                icon: isStarting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_arrow),
                label: Text(
                  isStarting ? 'Preparing schedule...' : 'Start this plan',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleList extends StatelessWidget {
  const _ScheduleList({
    required this.data,
    required this.updatingItems,
    required this.onOpenReading,
    required this.onToggleCompletion,
  });

  final _ReadingPlanDetailsData data;
  final Set<int> updatingItems;
  final ValueChanged<ReadingPlanItem> onOpenReading;
  final ValueChanged<ReadingPlanItem> onToggleCompletion;

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final items = [...data.items]
      ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber));

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            if (index > 0) const Divider(height: 1),
            _ReadingDayTile(
              item: items[index],
              bookName: data.bookNames[items[index].bookId] ?? 'Bible',
              isUpdating: updatingItems.contains(items[index].id),
              isActivePlan: data.plan.isActive,
              onOpen: () => onOpenReading(items[index]),
              onToggle: () => onToggleCompletion(items[index]),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReadingDayTile extends StatelessWidget {
  const _ReadingDayTile({
    required this.item,
    required this.bookName,
    required this.isUpdating,
    required this.isActivePlan,
    required this.onOpen,
    required this.onToggle,
  });

  final ReadingPlanItem item;
  final String bookName;
  final bool isUpdating;
  final bool isActivePlan;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final readingTitle =
        item.title ??
        (item.startChapter == item.endChapter
            ? '$bookName ${item.startChapter}'
            : '$bookName ${item.startChapter}–${item.endChapter}');

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: CircleAvatar(
        backgroundColor: item.completed
            ? theme.colorScheme.primaryContainer
            : theme.colorScheme.surfaceContainerHighest,
        child: item.completed
            ? Icon(Icons.check, color: theme.colorScheme.onPrimaryContainer)
            : Text('${item.dayNumber}'),
      ),
      title: Text('Day ${item.dayNumber}', style: theme.textTheme.labelLarge),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          readingTitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            decoration: item.completed ? TextDecoration.lineThrough : null,
            color: item.completed ? theme.colorScheme.onSurfaceVariant : null,
          ),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Open Bible reading',
            onPressed: onOpen,
            icon: const Icon(Icons.menu_book_outlined),
          ),
          if (isUpdating)
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Checkbox(
              value: item.completed,
              onChanged: isActivePlan ? (_) => onToggle() : null,
            ),
        ],
      ),
      onTap: onOpen,
    );
  }
}

// -----------------------------------------------------------------------------
// Small reusable components
// -----------------------------------------------------------------------------

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _InformationChip extends StatelessWidget {
  const _InformationChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Unable to load this reading plan.',
              style: TextStyle(fontSize: 18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadingPlanDetailsData {
  const _ReadingPlanDetailsData({
    required this.plan,
    required this.items,
    required this.progress,
    required this.bookNames,
  });

  final ReadingPlan plan;
  final List<ReadingPlanItem> items;
  final ReadingPlanProgress progress;
  final Map<int, String> bookNames;
}

String _formatDate(DateTime date) {
  final local = date.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');

  return '$day/$month/${local.year}';
}
