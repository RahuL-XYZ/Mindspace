import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../day/data/life_day.dart';
import '../../../day/providers/life_day_provider.dart';
import '../../providers/wellness_provider.dart';

class HydrationScreen extends ConsumerWidget {
  const HydrationScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = AppDateUtils.dateOnly(day ?? DateTime.now());
    final key = AppDateUtils.dayKey(date);
    final lifeDay = ref.watch(lifeDayProvider(key));
    final goals = ref.watch(wellnessGoalsProvider);
    final history = ref.watch(hydrationHistoryProvider(date));
    final total = lifeDay.waterMl ?? 0;
    final hasAny = lifeDay.water.isNotEmpty;
    final target = goals.hydrationTargetMl;
    final ratio = (total / target).clamp(0.0, 1.0);
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: MindspaceAppBar(
        title: 'Hydration',
        actions: [
          IconButton(
            tooltip: 'Hydration goal',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => _editGoal(context, ref, target),
          ),
        ],
      ),
      body: ListView(
        padding: AppDimensions.pagePadding,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppDateUtils.formatShortDate(date),
                  style: text.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      hasAny ? '$total mL' : 'Not logged',
                      style: text.headlineMedium,
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Text(
                      '/ $target mL goal',
                      style: text.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                LinearProgressIndicator(
                  value: hasAny ? ratio : 0,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: AppDimensions.md),
                Wrap(
                  spacing: AppDimensions.sm,
                  runSpacing: AppDimensions.sm,
                  children: [
                    for (final amount in [250, 500, 750])
                      FilledButton.tonal(
                        onPressed: () => _addWater(context, ref, key, amount),
                        child: Text('+$amount mL'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _addCustomWater(context, ref, key),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Custom'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Last 7 days'),
          AppCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final item in history)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.totalMl == null
                                ? '—'
                                : '${(item.totalMl! / 1000).toStringAsFixed(1)}L',
                            style: text.labelSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 72,
                            alignment: Alignment.bottomCenter,
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerHighest.withValues(
                                alpha: 0.45,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: item.totalMl == null
                                ? null
                                : FractionallySizedBox(
                                    heightFactor: (item.totalMl! / target)
                                        .clamp(0.08, 1.0),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: item.totalMl! >= target
                                            ? colors.primary
                                            : colors.secondary,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            DateFormat.E().format(item.date).substring(0, 2),
                            style: text.labelSmall?.copyWith(
                              color: item.dayKey == key
                                  ? colors.primary
                                  : colors.onSurfaceVariant,
                              fontWeight: item.dayKey == key
                                  ? FontWeight.w700
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Entries'),
          if (lifeDay.water.isEmpty)
            const EmptyState(
              icon: Icons.water_drop_outlined,
              title: 'No water logged yet',
              subtitle: 'Tap a quick-add button above to record your hydration.',
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = lifeDay.water.length - 1; i >= 0; i--) ...[
                    ListTile(
                      leading: const Icon(Icons.water_drop_outlined),
                      title: Text('${lifeDay.water[i].millilitres} mL'),
                      subtitle: Text(
                        DateFormat.jm().format(lifeDay.water[i].recordedAt),
                      ),
                      trailing: IconButton(
                        tooltip: 'Delete entry',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () =>
                            _deleteWater(context, ref, key, lifeDay.water[i].id),
                      ),
                    ),
                    if (i > 0) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addWater(
    BuildContext context,
    WidgetRef ref,
    String key,
    int ml,
  ) async {
    try {
      await editLifeDay(ref, key, (day) {
        return day.copyWith(
          water: [
            ...day.water,
            WaterEntry(const Uuid().v4(), ml, DateTime.now()),
          ],
        );
      });
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save water entry.')),
        );
      }
    }
  }

  Future<void> _deleteWater(
    BuildContext context,
    WidgetRef ref,
    String key,
    String id,
  ) async {
    try {
      await editLifeDay(
        ref,
        key,
        (day) => day.copyWith(
          water: day.water.where((entry) => entry.id != id).toList(),
        ),
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not delete water entry.')),
        );
      }
    }
  }

  Future<void> _addCustomWater(
    BuildContext context,
    WidgetRef ref,
    String key,
  ) async {
    final controller = TextEditingController();
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log water (mL)'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofocus: true,
          decoration: const InputDecoration(hintText: 'e.g. 350'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 1 && parsed <= 10000) {
                Navigator.pop(dialogContext, parsed);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && context.mounted) {
      await _addWater(context, ref, key, value);
    }
  }

  Future<void> _editGoal(
    BuildContext context,
    WidgetRef ref,
    int currentGoal,
  ) async {
    final controller = TextEditingController(text: '$currentGoal');
    final value = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Daily hydration goal (mL)'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          autofocus: true,
          decoration: const InputDecoration(helperText: '250 to 10,000 mL'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= 250 && parsed <= 10000) {
                Navigator.pop(dialogContext, parsed);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null) {
      final goals = ref.read(wellnessGoalsProvider);
      await updateWellness(
        ref,
        (repo) => repo.saveGoals(goals.copyWith(hydrationTargetMl: value)),
      );
    }
  }
}
