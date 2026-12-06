import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/mood_face_icon.dart';
import '../../../mood/data/models/mood_entry.dart';

class MoodDistributionChart extends StatelessWidget {
  const MoodDistributionChart({super.key, required this.distribution});

  final Map<MoodLevel, int> distribution;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = distribution.values.fold<int>(0, (sum, count) => sum + count);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mood Distribution', style: text.titleLarge),
          const SizedBox(height: AppDimensions.md),
          if (total == 0)
            Text('No mood check-ins in this period.', style: text.bodyMedium)
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final scaler = MediaQuery.textScalerOf(context);
                final diameter = math.min(
                  math.max(150.0, scaler.scale(14) * 10.7),
                  constraints.maxWidth,
                );
                final donut = SizedBox.square(
                  dimension: diameter,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ExcludeSemantics(
                        child: PieChart(
                          duration: AppDimensions.transition(context),
                          PieChartData(
                            centerSpaceRadius: diameter * 0.35,
                            sectionsSpace: 2,
                            pieTouchData: PieTouchData(enabled: false),
                            sections: [
                              for (final mood in MoodLevel.values.reversed)
                                if ((distribution[mood] ?? 0) > 0)
                                  PieChartSectionData(
                                    value: distribution[mood]!.toDouble(),
                                    color: mood.color,
                                    showTitle: false,
                                    radius: diameter * 0.13,
                                  ),
                            ],
                          ),
                        ),
                      ),
                      Semantics(
                        label: total == 1
                            ? '1 total check-in'
                            : '$total total check-ins',
                        excludeSemantics: true,
                        child: SizedBox(
                          width: diameter * 0.65,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('$total', style: text.headlineMedium),
                                Text(
                                  total == 1 ? 'check-in' : 'check-ins',
                                  style: text.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );

                final legend = Column(
                  children: [
                    for (final mood in MoodLevel.values.reversed)
                      _MoodLegendRow(
                        mood: mood,
                        count: distribution[mood] ?? 0,
                        total: total,
                      ),
                  ],
                );
                if (constraints.maxWidth <
                    diameter + scaler.scale(118) + AppDimensions.md) {
                  return Column(
                    children: [
                      Center(child: donut),
                      const SizedBox(height: AppDimensions.md),
                      legend,
                    ],
                  );
                }
                return Row(
                  children: [
                    donut,
                    const SizedBox(width: AppDimensions.lg),
                    Expanded(child: legend),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _MoodLegendRow extends StatelessWidget {
  const _MoodLegendRow({
    required this.mood,
    required this.count,
    required this.total,
  });

  final MoodLevel mood;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final percentage = count * 100 / total;
    final formatted = percentage > 0 && percentage < 0.1
        ? '<0.1%'
        : '${percentage.toStringAsFixed(percentage % 1 == 0 ? 0 : 1)}%';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.xs),
      child: Row(
        children: [
          MoodFaceIcon(mood: mood, size: 22),
          const SizedBox(width: AppDimensions.sm),
          Expanded(child: Text(mood.label, style: text.bodyMedium)),
          const SizedBox(width: AppDimensions.xs),
          Flexible(
            child: Text(
              '$count · $formatted',
              textAlign: TextAlign.end,
              style: text.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}
