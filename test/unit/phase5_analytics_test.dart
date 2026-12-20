import 'package:flutter_test/flutter_test.dart';
import 'package:mindspace/features/day/data/life_category.dart';
import 'package:mindspace/features/day/data/life_day.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/insights/data/life_analytics.dart';
import 'package:mindspace/features/life_finance/data/finance_models.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/wellness/data/wellness_models.dart';

void main() {
  test('DateRangeWindow computes expected day counts for all periods', () {
    final anchor = DateTime(2026, 12, 20);
    expect(DateRangeWindow.forPeriod(ReportPeriod.daily, anchor: anchor).dayCount, 1);
    expect(DateRangeWindow.forPeriod(ReportPeriod.weekly, anchor: anchor).dayCount, 7);
    expect(DateRangeWindow.forPeriod(ReportPeriod.monthly, anchor: anchor).dayCount, 30);
    expect(DateRangeWindow.forPeriod(ReportPeriod.quarterly, anchor: anchor).dayCount, 90);
    expect(DateRangeWindow.forPeriod(ReportPeriod.yearly, anchor: anchor).dayCount, 365);
    expect(
      DateRangeWindow.forPeriod(
        ReportPeriod.custom,
        customStart: DateTime(2026, 12, 10),
        customEnd: DateTime(2026, 12, 20),
      ).dayCount,
      11,
    );
  });

  test('empty window leaves averages null and gates recommendations', () {
    final window = DateRangeWindow.forPeriod(
      ReportPeriod.weekly,
      anchor: DateTime(2026, 12, 20),
    );
    final report = AnalyticsReport.build(
      window: window,
      moods: const [],
      sleeps: const [],
      journals: const [],
      days: const {},
      meals: const [],
      workouts: const [],
      wellnessSessions: const [],
      focusSessions: const [],
      usageEntries: const [],
      learningEntries: const [],
      transactions: const [],
      relationships: const [],
      memories: const [],
      achievements: const [],
    );

    expect(report.daysWithAnyLog, 0);
    expect(report.averageMoodScore, isNull);
    expect(report.averageSleepHours, isNull);
    expect(report.averageHydrationMl, isNull);
    expect(report.lifeBalance, hasLength(LifeCategory.values.length));
    expect(report.recommendations.single, contains('at least 3 days'));
    expect(report.accessibleSummary, contains('No mood check-ins recorded'));
  });

  test('aggregates provenance, currencies, and sample-size recommendations', () {
    final anchor = DateTime(2026, 12, 20);
    final window = DateRangeWindow.forPeriod(ReportPeriod.weekly, anchor: anchor);
    final sleeps = [
      for (var i = 0; i < 3; i++)
        SleepEntry(
          id: 's$i',
          sleepTime: anchor.subtract(Duration(days: i, hours: 5)),
          wakeTime: anchor.subtract(Duration(days: i)),
          duration: 5.5,
          quality: 3,
          date: anchor.subtract(Duration(days: i)),
        ),
    ];
    final moods = [
      MoodEntry(
        id: 'm1',
        moodIndex: MoodLevel.good.storageIndex,
        emotionIndices: const [],
        intensity: 6,
        createdAt: anchor,
      ),
    ];
    final report = AnalyticsReport.build(
      window: window,
      moods: moods,
      sleeps: sleeps,
      journals: const [],
      days: {
        '2026-12-20': LifeDay(water: [WaterEntry('w1', 2000, anchor)]),
      },
      meals: [
        MealEntry(
          id: 'v1',
          dayKey: '2026-12-20',
          type: MealType.breakfast,
          name: 'Oats',
          calories: 300,
          provenance: DataProvenance.verified,
          recordedAt: anchor,
        ),
        MealEntry(
          id: 'e1',
          dayKey: '2026-12-20',
          type: MealType.lunch,
          name: 'Wrap',
          calories: 500,
          provenance: DataProvenance.estimated,
          recordedAt: anchor,
        ),
      ],
      workouts: const [],
      wellnessSessions: const [],
      focusSessions: const [],
      usageEntries: const [],
      learningEntries: const [],
      transactions: [
        FinanceTransaction(
          id: 't1',
          dayKey: '2026-12-20',
          type: TransactionType.expense,
          category: FinanceCategory.food,
          title: 'Lunch',
          amountMinor: 25000,
          currencyCode: 'INR',
          recordedAt: anchor,
        ),
        FinanceTransaction(
          id: 't2',
          dayKey: '2026-12-20',
          type: TransactionType.expense,
          category: FinanceCategory.education,
          title: 'Ebook',
          amountMinor: 999,
          currencyCode: 'USD',
          recordedAt: anchor,
        ),
      ],
      relationships: const [],
      memories: const [],
      achievements: const [],
    );

    expect(report.verifiedCalories, 300);
    expect(report.estimatedCalories, 500);
    expect(report.financeByCurrency.keys, containsAll(['INR', 'USD']));
    expect(report.averageSleepHours, closeTo(5.5, 0.01));
    expect(report.recommendations.first, contains('average sleep is 5.5h'));
    expect(report.accessibleSummary, contains('Average sleep 5.5 hours'));
  });
}
