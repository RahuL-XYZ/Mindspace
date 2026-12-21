import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../day/data/life_day.dart';
import '../../../day/providers/life_day_provider.dart';
import '../../../profile/providers/notification_settings_provider.dart';
import 'daily_affirmation_card.dart';

class TodayRoutines extends ConsumerWidget {
  const TodayRoutines({super.key, required this.date});

  final DateTime date;

  static Future<void> show(BuildContext context, DateTime date) =>
      showModalBottomSheet<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: AppDimensions.pagePadding,
            child: TodayRoutines(date: date),
          ),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = AppDateUtils.dayKey(date);
    final daily = ref.watch(lifeDayProvider(key));
    final morning = daily.checkIn(CheckInPeriod.morning);
    final evening = daily.checkIn(CheckInPeriod.evening);
    final upcoming = _upcoming(
      ref.watch(notificationSettingsProvider),
      ref.read(notificationServiceProvider),
      DateTime.now(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Daily routines'),
        if (morning.answers['intention'] case final intention?)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Intention'),
            subtitle: Text(intention),
          ),
        for (final period in CheckInPeriod.values)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              daily.checkIn(period).completed
                  ? Icons.check_circle_outline
                  : Icons.circle_outlined,
            ),
            title: Text(period.label),
            subtitle: Text(
              daily.checkIn(period).completed
                  ? 'Complete'
                  : daily.checkIn(period).started
                  ? 'Continue draft'
                  : 'Optional',
            ),
            onTap: () => context.push('/check-in/${period.name}?day=$key'),
          ),
        if (evening.answers['lessons'] case final reflection?)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Daily reflection'),
            subtitle: Text(reflection),
          ),
        if (upcoming != null && AppDateUtils.isSameDay(date, DateTime.now()))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_none),
            title: Text(upcoming.preference.title),
            subtitle: Text(
              '${AppDateUtils.formatShortDate(upcoming.time)} · ${AppDateUtils.formatTime(upcoming.time)}',
            ),
            onTap: () => context.push('/profile/notifications'),
          ),
        const SizedBox(height: AppDimensions.lg),
        const DailyAffirmationCard(),
      ],
    );
  }

  ({ReminderPreference preference, DateTime time})? _upcoming(
    List<ReminderPreference> preferences,
    NotificationService notifications,
    DateTime now,
  ) {
    ({ReminderPreference preference, DateTime time})? next;
    for (final preference in preferences) {
      final time = notifications.upcomingOccurrence(preference, now);
      if (time != null && (next == null || time.isBefore(next.time))) {
        next = (preference: preference, time: time);
      }
    }
    return next;
  }
}
