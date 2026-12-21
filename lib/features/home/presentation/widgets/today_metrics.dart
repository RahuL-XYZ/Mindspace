import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../day/presentation/widgets/day_actions.dart';
import '../../../day/providers/day_preferences_provider.dart';
import '../../../day/providers/day_tracking_provider.dart';
import '../../../day/providers/life_day_provider.dart';

class TodayMetrics extends ConsumerWidget {
  const TodayMetrics({super.key, required this.day, required this.metrics});

  final String day;
  final List<TodayMetric> metrics;

  Future<void> _addWater(BuildContext context, WidgetRef ref) async {
    final amount = await showModalBottomSheet<int>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: AppDimensions.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(title: 'Log water'),
              for (final ml in [250, 500])
                ListTile(
                  title: Text('Add $ml mL water'),
                  onTap: () => Navigator.pop(context, ml),
                ),
              ListTile(
                title: const Text('Custom amount'),
                onTap: () => Navigator.pop(context, 0),
              ),
              ListTile(
                title: const Text('View hydration history'),
                onTap: () => Navigator.pop(context, -1),
              ),
            ],
          ),
        ),
      ),
    );
    if (amount == null || !context.mounted) return;

    if (amount < 0) {
      context.push('/track/hydration?day=$day');
    } else if (amount == 0) {
      await logWater(context, ref, day);
    } else if (await addWater(context, ref, day, amount) && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Added $amount mL water')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daily = ref.watch(lifeDayProvider(day));
    final sleep = ref.watch(dayRecordsProvider(day)).sleep.firstOrNull;
    final colors = context.mindspaceColors;
    final text = Theme.of(context).textTheme;

    String? metricValue(TodayMetric metric) {
      if (metric == TodayMetric.sleep) {
        return sleep == null ? null : '${sleep.duration.toStringAsFixed(1)} h';
      }
      if (metric == TodayMetric.water) {
        final ml = daily.waterMl;
        return ml == null ? null : '$ml mL';
      }
      final kind = metric.dayMetric!;
      final value = daily.metrics[kind];
      return value == null ? null : '$value ${kind.unit}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Essential tracking',
          actionLabel: 'Customize',
          onAction: () => context.push('/profile/daily'),
        ),
        if (metrics.isEmpty)
          Text(
            'Choose the metrics you want to see here.',
            style: text.bodySmall,
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final minWidth = MediaQuery.textScalerOf(context).scale(14) * 10;
            final twoColumns = constraints.maxWidth >= minWidth * 2;
            final width = twoColumns
                ? (constraints.maxWidth - AppDimensions.md) / 2
                : constraints.maxWidth;

            return Wrap(
              spacing: AppDimensions.md,
              runSpacing: AppDimensions.xs,
              children: [
                for (final metric in metrics)
                  SizedBox(
                    width: width,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusSm,
                      ),
                      onTap: () async {
                        switch (metric) {
                          case TodayMetric.sleep:
                            final id = sleep == null ? '' : '&id=${sleep.id}';
                            context.push('/sleep?day=$day$id');
                          case TodayMetric.water:
                            await _addWater(context, ref);
                          default:
                            await logDayMetric(
                              context,
                              ref,
                              day,
                              metric.dayMetric!,
                            );
                        }
                      },
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: colors.border)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppDimensions.md,
                          ),
                          child: Row(
                            children: [
                              Icon(_icon(metric), color: colors.primary),
                              const SizedBox(width: AppDimensions.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(metric.label, style: text.titleSmall),
                                    Text(
                                      metricValue(metric) ?? 'Not logged',
                                      style: text.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                size: AppDimensions.iconSm,
                                color: colors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  IconData _icon(TodayMetric metric) => switch (metric) {
    TodayMetric.sleep => Icons.bedtime_outlined,
    TodayMetric.water => Icons.water_drop_outlined,
    TodayMetric.focus => Icons.timer_outlined,
    TodayMetric.screenTime => Icons.phone_android_outlined,
    TodayMetric.energy => Icons.bolt_outlined,
    TodayMetric.activity => Icons.directions_walk_outlined,
    TodayMetric.stress => Icons.psychology_outlined,
    TodayMetric.sunlight => Icons.wb_sunny_outlined,
  };
}
