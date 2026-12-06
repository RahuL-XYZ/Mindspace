import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/mood_face_icon.dart';
import '../../../thought_journal/data/models/thought_entry.dart';
import '../../data/models/mood_entry.dart';
import '../../providers/mood_provider.dart';
import '../widgets/mood_checkin_sheet.dart';

/// Displays mood check-in history, monthly calendar dots, and quick add.
class MoodHistoryScreen extends ConsumerStatefulWidget {
  const MoodHistoryScreen({super.key});

  @override
  ConsumerState<MoodHistoryScreen> createState() => _MoodHistoryScreenState();
}

class _MoodHistoryScreenState extends ConsumerState<MoodHistoryScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(moodListProvider);
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    final filtered = _selectedDay == null
        ? entries
        : entries
              .where((e) => AppDateUtils.isSameDay(e.createdAt, _selectedDay!))
              .toList();

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: MindspaceAppBar(
          title: 'Mood History',
          actions: [
            if (_selectedDay != null)
              TextButton(
                onPressed: () => setState(() => _selectedDay = null),
                child: const Text('Show All'),
              ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => MoodCheckinSheet.show(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Check in'),
        ),
        body: entries.isEmpty
            ? EmptyState(
                icon: Icons.mood_rounded,
                title: 'No mood check-ins yet',
                subtitle: 'Track how you feel throughout the day to notice gentle patterns over time.',
                actionLabel: 'Log Your Mood',
                onAction: () => MoodCheckinSheet.show(context),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.lg,
                  AppDimensions.sm,
                  AppDimensions.lg,
                  96,
                ),
                children: [
                  _MoodCalendarCard(
                    focusedMonth: _focusedMonth,
                    selectedDay: _selectedDay,
                    entries: entries,
                    onMonthChanged: (m) => setState(() => _focusedMonth = m),
                    onDaySelected: (day) {
                      setState(() {
                        if (_selectedDay != null &&
                            AppDateUtils.isSameDay(_selectedDay!, day)) {
                          _selectedDay = null;
                        } else {
                          _selectedDay = day;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: AppDimensions.xl),
                  Text(
                    _selectedDay == null
                        ? 'Recent Check-ins (${filtered.length})'
                        : 'Check-ins on ${AppDateUtils.formatShortDate(_selectedDay!)}',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppDimensions.md),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppDimensions.xxl,
                      ),
                      child: Center(
                        child: Text(
                          'No check-ins recorded on this day.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    ...filtered.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppDimensions.md,
                        ),
                        child: _MoodHistoryCard(
                          entry: entry,
                          onDelete: () async {
                            final confirmed = await ConfirmDialog.show(
                              context,
                              title: 'Delete mood check-in?',
                              message:
                                  'This entry will be permanently removed.',
                              confirmLabel: 'Delete',
                              isDestructive: true,
                            );
                            if (confirmed && context.mounted) {
                              await ref
                                  .read(moodListProvider.notifier)
                                  .deleteMood(entry.id);
                            }
                          },
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _MoodCalendarCard extends StatelessWidget {
  const _MoodCalendarCard({
    required this.focusedMonth,
    required this.selectedDay,
    required this.entries,
    required this.onMonthChanged,
    required this.onDaySelected,
  });

  final DateTime focusedMonth;
  final DateTime? selectedDay;
  final List<MoodEntry> entries;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final daysInMonth = DateUtils.getDaysInMonth(
      focusedMonth.year,
      focusedMonth.month,
    );
    final firstWeekday = DateTime(
      focusedMonth.year,
      focusedMonth.month,
      1,
    ).weekday;
    final leadingEmpty = firstWeekday - 1;

    final dayMoodMap = <int, MoodLevel>{};
    for (final e in entries) {
      if (e.createdAt.year == focusedMonth.year &&
          e.createdAt.month == focusedMonth.month) {
        dayMoodMap.putIfAbsent(e.createdAt.day, () => e.mood);
      }
    }

    final textScale = MediaQuery.textScalerOf(context);
    final dayHeight = math.max(48.0, textScale.scale(13) * 1.4 + 22);
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Previous month',
                onPressed: () => onMonthChanged(
                  DateTime(focusedMonth.year, focusedMonth.month - 1),
                ),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  DateFormat.yMMMM().format(focusedMonth),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                onPressed: () => onMonthChanged(
                  DateTime(focusedMonth.year, focusedMonth.month + 1),
                ),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = math.max(
                constraints.maxWidth,
                7 * AppDimensions.minTouchTarget,
              );
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (final label in const [
                            'M',
                            'T',
                            'W',
                            'T',
                            'F',
                            'S',
                            'S',
                          ])
                            Expanded(
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.xs),
                      GridView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: leadingEmpty + daysInMonth,
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisExtent: dayHeight,
                        ),
                        itemBuilder: (context, index) {
                          if (index < leadingEmpty) {
                            return const SizedBox.shrink();
                          }
                          final day = index - leadingEmpty + 1;
                          final date = DateTime(
                            focusedMonth.year,
                            focusedMonth.month,
                            day,
                          );
                          final mood = dayMoodMap[day];
                          final selected = DateUtils.isSameDay(
                            selectedDay,
                            date,
                          );
                          final dateLabel = AppDateUtils.formatFullDate(date);
                          final shape = BorderRadius.circular(
                            AppDimensions.radiusMd,
                          );
                          return Semantics(
                            label: mood == null
                                ? dateLabel
                                : '$dateLabel, ${mood.label}',
                            selected: selected,
                            button: true,
                            onTap: () => onDaySelected(date),
                            excludeSemantics: true,
                            child: Material(
                              color: selected
                                  ? colors.primarySoft
                                  : Colors.transparent,
                              borderRadius: shape,
                              child: InkWell(
                                onTap: () => onDaySelected(date),
                                borderRadius: shape,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$day',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: colors.textPrimary,
                                          ),
                                    ),
                                    if (mood != null) ...[
                                      const SizedBox(height: AppDimensions.xs),
                                      MoodFaceIcon(mood: mood, size: 12),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MoodHistoryCard extends StatelessWidget {
  const _MoodHistoryCard({required this.entry, required this.onDelete});

  final MoodEntry entry;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final mood = entry.mood;

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MoodFaceIcon(mood: mood, size: 46),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      mood.label,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Text(
                      '• ${entry.intensity}/10',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  AppDateUtils.formatDateTime(entry.createdAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (entry.emotionIndices.isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.sm),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: entry.emotionIndices.map((idx) {
                      final e = ThoughtEmotion.fromIndex(idx);
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: e.color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(
                            AppDimensions.radiusPill,
                          ),
                        ),
                        child: Text(
                          e.label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (entry.note != null && entry.note!.isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.sm),
                  Text(entry.note!, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 20,
              color: colors.textSecondary,
            ),
            tooltip: 'Delete',
          ),
        ],
      ),
    );
  }
}
