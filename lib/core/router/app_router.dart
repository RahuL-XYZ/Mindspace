import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/day/data/life_category.dart';
import '../../features/day/data/life_day.dart';
import '../../features/day/presentation/screens/check_in_screen.dart';
import '../../features/day/presentation/screens/day_preferences_screen.dart';
import '../../features/day/presentation/screens/life_calendar_screen.dart';
import '../../features/day/presentation/screens/track_screen.dart';
import '../../features/exercises/presentation/screens/breathing_exercise_screen.dart';
import '../../features/exercises/presentation/screens/exercises_screen.dart';
import '../../features/exercises/presentation/screens/grounding_exercise_screen.dart';
import '../../features/exercises/presentation/screens/mindful_pause_screen.dart';
import '../../features/exercises/presentation/screens/thought_reframe_screen.dart';
import '../../features/habits/presentation/screens/habits_screen.dart';
import '../../features/habits/presentation/screens/sleep_tracker_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/insights/presentation/screens/insights_screen.dart';
import '../../features/insights/presentation/screens/life_reports_screen.dart';
import '../../features/integrations/presentation/screens/integrations_screen.dart';
import '../../features/journal/presentation/screens/journal_detail_screen.dart';
import '../../features/journal/presentation/screens/journal_form_screen.dart';
import '../../features/life_finance/presentation/screens/finance_hub_screen.dart';
import '../../features/life_finance/presentation/screens/personal_life_screen.dart';
import '../../features/mood/presentation/screens/mood_history_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/profile/presentation/screens/notification_settings_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/providers/settings_provider.dart';
import '../../features/productivity/presentation/screens/digital_usage_screen.dart';
import '../../features/productivity/presentation/screens/focus_timer_screen.dart';
import '../../features/productivity/presentation/screens/growth_hub_screen.dart';
import '../../features/productivity/presentation/screens/tasks_screen.dart';
import '../../features/soundscapes/presentation/screens/soundscape_player_screen.dart';
import '../../features/soundscapes/presentation/screens/soundscapes_screen.dart';
import '../../features/thought_journal/presentation/screens/journal_hub_screen.dart';
import '../../features/thought_journal/presentation/screens/thought_detail_screen.dart';
import '../../features/thought_journal/presentation/screens/thought_form_screen.dart';
import '../../features/wellness/presentation/screens/body_measurements_screen.dart';
import '../../features/wellness/presentation/screens/hydration_screen.dart';
import '../../features/wellness/presentation/screens/nutrition_screen.dart';
import '../../features/wellness/presentation/screens/wellness_sessions_screen.dart';
import '../../features/wellness/presentation/screens/workouts_screen.dart';
import '../widgets/bottom_nav_shell.dart';
import '../utils/date_utils.dart';

DateTime? _selectedDay(GoRouterState state) {
  final date = AppDateUtils.parseDay(state.uri.queryParameters['day']);
  if (date == null ||
      date.year < 1900 ||
      date.isAfter(AppDateUtils.dateOnly(DateTime.now()))) {
    return null;
  }
  return date;
}

class _OnboardingRefreshNotifier extends ChangeNotifier {
  _OnboardingRefreshNotifier(Ref ref) {
    ref.listen<bool>(
      settingsProvider.select((s) => s.hasCompletedOnboarding),
      (_, _) => notifyListeners(),
    );
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final rootNavigatorKey = GlobalKey<NavigatorState>();
  final refreshNotifier = _OnboardingRefreshNotifier(ref);

  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final onboarded = ref.read(settingsProvider).hasCompletedOnboarding;
      final isOnboarding = state.matchedLocation == '/onboarding';
      if (!onboarded && !isOnboarding) return '/onboarding';
      if (onboarded && isOnboarding) return '/';
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return BottomNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/track',
                builder: (context, state) =>
                    TrackScreen(day: _selectedDay(state)),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/journal',
                builder: (context, state) {
                  final tabParam = state.uri.queryParameters['tab'];
                  final initialTab = tabParam == 'daily' ? 1 : 0;
                  return JournalHubScreen(initialTab: initialTab);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                builder: (context, state) => const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/onboarding',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/auth',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/mood/history',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MoodHistoryScreen(),
      ),
      GoRoute(
        path: '/sleep',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => SleepTrackerScreen(
          day: _selectedDay(state),
          entryId: state.uri.queryParameters['id'],
        ),
      ),
      GoRoute(
        path: '/track/hydration',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => HydrationScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/track/nutrition',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => NutritionScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/track/workouts',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => WorkoutsScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/track/body',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            BodyMeasurementsScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/track/sessions',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            WellnessSessionsScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/track/tasks',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => TasksScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/track/focus-timer',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FocusTimerScreen(),
      ),
      GoRoute(
        path: '/track/digital-usage',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            DigitalUsageScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/track/growth',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return GrowthHubScreen(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/track/finance',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return FinanceHubScreen(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/track/personal-life',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return PersonalLifeScreen(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/habits',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => HabitsScreen(
          day: _selectedDay(state),
          category: LifeCategory.values
              .where(
                (category) =>
                    category.name == state.uri.queryParameters['category'],
              )
              .firstOrNull,
        ),
      ),
      GoRoute(
        path: '/calendar',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            LifeCalendarScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/insights/reports',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LifeReportsScreen(),
      ),
      GoRoute(
        path: '/check-in/:period',
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) =>
            CheckInPeriod.values.any(
              (period) => period.name == state.pathParameters['period'],
            )
            ? null
            : '/',
        builder: (context, state) => CheckInScreen(
          date: _selectedDay(state) ?? AppDateUtils.dateOnly(DateTime.now()),
          period: CheckInPeriod.values.byName(state.pathParameters['period']!),
        ),
      ),
      GoRoute(
        path: '/profile/daily',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const DayPreferencesScreen(),
      ),
      GoRoute(
        path: '/profile/integrations',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const IntegrationsScreen(),
      ),
      GoRoute(
        path: '/exercises',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ExercisesScreen(),
      ),
      GoRoute(
        path: '/exercises/breathing',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const BreathingExerciseScreen(),
      ),
      GoRoute(
        path: '/exercises/grounding',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const GroundingExerciseScreen(),
      ),
      GoRoute(
        path: '/exercises/reframe',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ThoughtReframeScreen(),
      ),
      GoRoute(
        path: '/exercises/pause',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const MindfulPauseScreen(),
      ),
      GoRoute(
        path: '/soundscapes',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SoundscapesScreen(),
      ),
      GoRoute(
        path: '/soundscapes/player',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            SoundscapePlayerScreen(soundId: state.uri.queryParameters['id']),
      ),
      GoRoute(
        path: '/profile/notifications',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/journal/quick',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            ThoughtFormScreen(isQuickCapture: true, day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/journal/new',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            ThoughtFormScreen(day: _selectedDay(state)),
      ),
      GoRoute(
        path: '/journal/thought/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            ThoughtDetailScreen(thoughtId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/journal/thought/:id/edit',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            ThoughtFormScreen(thoughtId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/journal/daily/new',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => JournalFormScreen(
          initialPrompt: state.uri.queryParameters['prompt'],
          day: _selectedDay(state),
        ),
      ),
      GoRoute(
        path: '/journal/daily/:id',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            JournalDetailScreen(entryId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/journal/daily/:id/edit',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            JournalFormScreen(entryId: state.pathParameters['id']),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refreshNotifier.dispose();
  });
  return router;
});
