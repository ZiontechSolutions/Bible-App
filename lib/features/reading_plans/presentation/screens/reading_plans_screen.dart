import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/services/built_in_reading_plan_service.dart';
import '../../domain/models/reading_plan.dart';
import '../providers/reading_plan_providers.dart';

class ReadingPlansScreen extends ConsumerStatefulWidget {
  const ReadingPlansScreen({super.key});

  @override
  ConsumerState<ReadingPlansScreen> createState() => _ReadingPlansScreenState();
}

class _ReadingPlansScreenState extends ConsumerState<ReadingPlansScreen> {
  late Future<List<_ReadingPlanCardData>> _plansFuture;

  @override
  void initState() {
    super.initState();
    _plansFuture = _loadPlans();
  }

  Future<List<_ReadingPlanCardData>> _loadPlans() async {
    final service = ref.read(builtInReadingPlanServiceProvider);

    final plans = await service.ensureBuiltInPlans();
    final results = <_ReadingPlanCardData>[];

    for (final plan in plans) {
      final progress = await service.getProgress(plan.id);

      results.add(_ReadingPlanCardData(plan: plan, progress: progress));
    }

    return results;
  }

  Future<void> _refresh() async {
    final future = _loadPlans();

    setState(() {
      _plansFuture = future;
    });

    await future;
  }

  Future<void> _startPlan(_ReadingPlanCardData data) async {
    final service = ref.read(builtInReadingPlanServiceProvider);
    final wasActive = data.plan.isActive;

    try {
      await service.startOrResumePlan(data.plan.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasActive ? 'Reading plan resumed.' : '${data.plan.name} started.',
          ),
        ),
      );

      await _refresh();
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to start reading plan: $error')),
      );
    }
  }

  void _viewPlan(_ReadingPlanCardData data) {
    context.push('/reading-plans/${data.plan.id}');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Reading Plans')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<_ReadingPlanCardData>>(
          future: _plansFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 100),
                  const Icon(Icons.menu_book_outlined, size: 56),
                  const SizedBox(height: 16),
                  Text(
                    'Unable to load reading plans.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text('${snapshot.error}', textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  Center(
                    child: FilledButton.icon(
                      onPressed: _refresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ),
                ],
              );
            }

            final plans = snapshot.data ?? const [];

            if (plans.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  Center(child: Text('No reading plans are available.')),
                ],
              );
            }

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Grow through daily Bible reading',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose a reading plan and follow your progress '
                  'through Scripture.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                ...plans.map(
                  (data) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: _ReadingPlanCard(
                      data: data,
                      onView: () => _viewPlan(data),
                      onStart: () => _startPlan(data),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReadingPlanCard extends StatelessWidget {
  const _ReadingPlanCard({
    required this.data,
    required this.onView,
    required this.onStart,
  });

  final _ReadingPlanCardData data;
  final VoidCallback onView;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final plan = data.plan;
    final progress = data.progress;

    final hasStarted = plan.startDate != null;
    final isActive = plan.isActive;
    final percentage = progress.completionPercentage.clamp(0.0, 1.0);

    final durationDays = progress.totalDays > 0
        ? progress.totalDays
        : _durationFor(plan.name);

    final startButtonLabel = isActive
        ? 'Continue Plan'
        : hasStarted
        ? 'Resume Plan'
        : 'Start Plan';

    final startButtonIcon = isActive
        ? Icons.play_arrow
        : hasStarted
        ? Icons.play_circle_outline
        : Icons.flag_outlined;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _iconForPlan(plan.name),
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$durationDays days',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isActive)
                  const Chip(
                    avatar: Icon(Icons.check_circle_outline, size: 18),
                    label: Text('Active'),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              plan.description ?? 'A guided Bible reading plan.',
              style: theme.textTheme.bodyMedium,
            ),
            if (hasStarted) ...[
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${progress.completedDays} of '
                      '${progress.totalDays} days completed',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${(percentage * 100).round()}%',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: percentage,
                minHeight: 7,
                borderRadius: BorderRadius.circular(10),
              ),
              if (plan.endDate != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Expected completion: ${_formatDate(plan.endDate!)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onView,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('View Plan'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onStart,
                    icon: Icon(startButtonIcon),
                    label: Text(startButtonLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForPlan(String name) {
    if (name == 'Bible in One Year') {
      return Icons.menu_book_outlined;
    }

    if (name == 'New Testament in 90 Days') {
      return Icons.bolt_outlined;
    }

    if (name == 'New Testament in Six Months') {
      return Icons.calendar_month_outlined;
    }

    return Icons.auto_stories_outlined;
  }

  int _durationFor(String name) {
    for (final definition in BuiltInReadingPlanService.definitions) {
      if (definition.name == name) {
        return definition.durationDays;
      }
    }

    return 0;
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');

    return '$day/$month/${local.year}';
  }
}

class _ReadingPlanCardData {
  const _ReadingPlanCardData({required this.plan, required this.progress});

  final ReadingPlan plan;
  final ReadingPlanProgress progress;
}
