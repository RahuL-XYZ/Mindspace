import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/app.dart';
import 'package:mindspace/core/services/notification_service.dart';
import 'package:mindspace/core/utils/date_utils.dart';
import 'package:mindspace/features/auth/providers/auth_provider.dart';
import 'package:mindspace/features/auth/presentation/screens/auth_screen.dart';
import 'package:mindspace/features/sync/data/firestore_sync_service.dart';
import 'package:mindspace/features/sync/providers/sync_provider.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/day/data/life_day.dart';
import 'package:mindspace/features/day/data/life_day_repository.dart';
import 'package:mindspace/core/widgets/mood_selector.dart';
import 'package:mindspace/core/widgets/app_bottom_navigation.dart';
import 'package:mindspace/features/habits/data/models/habit.dart';
import 'package:mindspace/features/habits/data/models/habit_completion.dart';
import 'package:mindspace/features/habits/data/models/sleep_entry.dart';
import 'package:mindspace/features/journal/data/models/journal_entry.dart';
import 'package:mindspace/features/mood/data/models/mood_entry.dart';
import 'package:mindspace/features/profile/providers/settings_provider.dart';
import 'package:mindspace/features/thought_journal/data/models/thought_entry.dart';
import 'package:mindspace/features/thought_journal/presentation/screens/thought_form_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_widget_test_');
    Hive.init(tempDir.path);
    HiveDatabase.registerAdapters();
    await Hive.openBox<MoodEntry>(HiveDatabase.moodBoxName);
    await Hive.openBox<ThoughtEntry>(HiveDatabase.thoughtBoxName);
    await Hive.openBox<JournalEntry>(HiveDatabase.journalBoxName);
    await Hive.openBox<Habit>(HiveDatabase.habitBoxName);
    await Hive.openBox<HabitCompletion>(HiveDatabase.habitCompletionBoxName);
    await Hive.openBox<SleepEntry>(HiveDatabase.sleepBoxName);
    await HiveDatabase.openLifeBoxes();
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('MoodSelector renders all 5 moods and triggers callback', (
    tester,
  ) async {
    MoodLevel? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoodSelector(
            selectedMood: null,
            onSelected: (m) => selected = m,
          ),
        ),
      ),
    );

    expect(find.text('Great'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Okay'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('Anxious'), findsOneWidget);

    await tester.tap(find.text('Good'));
    expect(selected, MoodLevel.good);
  });

  testWidgets(
    'MindspaceApp renders Home and navigates across four tabs and opens Profile',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'mindspace_onboarding_done': true,
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MindspaceApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('How are you feeling?'), findsOneWidget);

      await _openTab(tester, 'Journal');
      expect(find.text('Thought Journal'), findsOneWidget);

      await _openTab(tester, 'Insights');
      expect(find.text('No insights for this period'), findsOneWidget);

      await _openTab(tester, 'Life');
      expect(find.text('Life categories'), findsOneWidget);
      await _openTab(tester, 'Today');
      await tester.scrollUntilVisible(find.text('Take a breathing break'), 180);
      await tester.tap(find.text('Take a breathing break'));
      await tester.pumpAndSettle();
      expect(find.text('Guided Breathing'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      await _openTab(tester, 'Today');
      await tester.scrollUntilVisible(find.byTooltip('Open profile'), -180);
      await tester.ensureVisible(find.byTooltip('Open profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open profile'));
      await tester.pumpAndSettle();
      expect(find.text('Profile & Settings'), findsOneWidget);
    },
  );

  testWidgets('ThoughtFormScreen validates required fields', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ThoughtFormScreen(isQuickCapture: true)),
      ),
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Thought title is required'), findsOneWidget);
    expect(find.text('Thought description is required'), findsOneWidget);
  });

  testWidgets(
    'Small screens support large text, dark mode, and back-to-back tabs',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final prefs = await _onboardedPreferences();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MindspaceApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await _openTab(tester, 'Journal');
      await tester.enterText(find.byType(TextField), 'test query');
      addTearDown(tester.view.resetViewInsets);
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      await tester.pumpAndSettle();
      expect(find.byType(AppBottomNavigation), findsNothing);
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      for (final (tab, heading) in [
        ('Journal', 'Thought Journal'),
        ('Insights', 'No insights for this period'),
        ('Life', 'Life categories'),
      ]) {
        await _openTab(tester, tab);
        expect(find.text(heading), findsOneWidget);
        expect(tester.takeException(), isNull, reason: tab);
      }

      await _openTab(tester, 'Today');
      await tester.tap(find.byTooltip('Open profile'));
      await tester.pumpAndSettle();
      expect(find.text('Profile & Settings'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Dark'), 140);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Home persists quick and detailed check-ins and opens history', (
    tester,
  ) async {
    final prefs = await _onboardedPreferences();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MindspaceApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Good'));
    await _tapAndWrite(tester, find.text('Good'), HiveDatabase.moodBox);

    expect(HiveDatabase.moodBox.values.single.mood, MoodLevel.good);
    await tester.ensureVisible(find.text('Add details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Low').last);
    await tester.enterText(find.byType(TextField), 'A slower day');
    await tester.ensureVisible(find.text('Save Check-in'));
    await _tapAndWrite(
      tester,
      find.text('Save Check-in'),
      HiveDatabase.moodBox,
    );

    expect(HiveDatabase.moodBox.length, 2);
    final detailed = HiveDatabase.moodBox.values.singleWhere(
      (entry) => entry.mood == MoodLevel.low,
    );
    expect(detailed.note, 'A slower day');

    final today = DateTime.now();
    final previousDay = DateTime(today.year, today.month, today.day - 1);
    await _openDateOptions(tester, today);
    await tester.tap(find.text('Choose date'));
    await tester.pumpAndSettle();
    final dialog = find.byType(DatePickerDialog);
    final localizations = MaterialLocalizations.of(tester.element(dialog));
    if (today.month != previousDay.month) {
      await tester.tap(find.byTooltip(localizations.previousMonthTooltip));
      await tester.pumpAndSettle();
    }
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('${previousDay.day}')),
    );
    await tester.tap(find.text(localizations.okButtonLabel));
    await tester.pumpAndSettle();
    expect(find.text(AppDateUtils.formatFullDate(previousDay)), findsOneWidget);
    expect(find.text('Day overview'), findsOneWidget);
    await _openDateOptions(tester, previousDay);
    await tester.tap(find.text('Mood history'));
    await tester.pumpAndSettle();
    expect(find.text('Mood History'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() => HiveDatabase.moodBox.clear());
  });

  testWidgets(
    'Today logs water, records a local habit, and reopens the same day in Calendar',
    (tester) async {
      tester.view.physicalSize = const Size(450, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final prefs = await _onboardedPreferences();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MindspaceApp(),
        ),
      );
      await tester.pumpAndSettle();
      final today = AppDateUtils.dayKey(DateTime.now());
      final addWater = find.text('Add 250 mL water');
      await tester.scrollUntilVisible(find.text('Water'), 180);
      await tester.tap(find.text('Water'));
      await tester.pumpAndSettle();
      await _tapAndWrite(tester, addWater, HiveDatabase.lifeDayBox);
      expect(
        LifeDayRepository(HiveDatabase.lifeDayBox).read(today).waterMl,
        250,
      );

      await _openTab(tester, 'Life');
      await tester.tap(find.text('All habits'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Habit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Read a page');
      final save = find.text('Save habit');
      await tester.pumpAndSettle();
      await _tapAndWrite(tester, save, HiveDatabase.localHabitBox);
      expect(
        HiveDatabase.habitBox.values.where(
          (habit) => habit.name == 'Read a page',
        ),
        isEmpty,
      );
      final checkbox = find.descendant(
        of: find
            .ancestor(
              of: find.text('Read a page'),
              matching: find.byType(ListTile),
            )
            .first,
        matching: find.byType(Checkbox),
      );
      await _tapAndWrite(
        tester,
        checkbox,
        HiveDatabase.localHabitCompletionBox,
      );
      expect(
        HiveDatabase.localHabitCompletionBox.values.single.isCompleted,
        isTrue,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      await _openTab(tester, 'Today');
      await _openDateOptions(tester, DateTime.now());
      await tester.tap(find.text('Life Calendar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Day'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 1 completed'), findsOneWidget);
      expect(find.text('Water · 250 mL'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        await HiveDatabase.localHabitCompletionBox.clear();
        await HiveDatabase.localHabitBox.clear();
        await HiveDatabase.lifeDayBox.clear();
      });
    },
  );

  testWidgets(
    'Today saves an inline priority and remembers up to four selected metrics',
    (tester) async {
      tester.view.physicalSize = const Size(450, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final prefs = await _onboardedPreferences();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MindspaceApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add priority'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Take a walk');
      await _tapAndWrite(tester, find.text('Save'), HiveDatabase.lifeDayBox);
      await _tapAndWrite(
        tester,
        find.byType(Checkbox),
        HiveDatabase.lifeDayBox,
      );
      final day = AppDateUtils.dayKey(DateTime.now());
      expect(
        LifeDayRepository(HiveDatabase.lifeDayBox)
            .read(day)
            .completedPriorities,
        1,
      );

      await tester.scrollUntilVisible(find.text('Customize'), 180);
      await tester.tap(find.text('Customize'));
      await tester.pumpAndSettle();
      Finder metric(String label) =>
          find.widgetWithText(CheckboxListTile, label);
      await tester.scrollUntilVisible(metric('Sleep'), 140);
      expect(
        tester.widget<CheckboxListTile>(metric('Energy')).onChanged,
        isNull,
      );
      await tester.tap(metric('Sleep'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(metric('Energy'), 140);
      await tester.tap(metric('Energy'));
      await tester.pumpAndSettle();
      expect(
        prefs.getStringList('today_tracking_metrics'),
        unorderedEquals(['water', 'focus', 'screenTime', 'energy']),
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Energy'), 140);
      expect(find.text('Sleep'), findsNothing);
      await tester.runAsync(() => HiveDatabase.lifeDayBox.clear());
    },
  );

  testWidgets(
    'Morning draft and evening completion persist after reopening Today',
    (tester) async {
      final prefs = await _onboardedPreferences();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MindspaceApp(),
        ),
      );
      await tester.pumpAndSettle();
      final today = AppDateUtils.dayKey(DateTime.now());
      await _openDateOptions(tester, DateTime.now());
      await tester.tap(find.text('Daily routines'));
      await tester.pumpAndSettle();
      final morning = find.text('Morning check-in');
      await tester.ensureVisible(morning);
      await tester.tap(morning);
      await tester.pumpAndSettle();
      final draft = find.text('Save draft');
      await tester.scrollUntilVisible(draft, 350);
      await tester.pumpAndSettle();
      await _tapAndWrite(tester, draft, HiveDatabase.lifeDayBox);
      expect(find.text('Continue draft'), findsOneWidget);

      final evening = find.text('Evening check-in');
      await tester.ensureVisible(evening);
      await tester.tap(evening);
      await tester.pumpAndSettle();
      final complete = find.text('Complete check-in');
      await tester.scrollUntilVisible(complete, 350);
      await tester.pumpAndSettle();
      await _tapAndWrite(tester, complete, HiveDatabase.lifeDayBox);
      final day = LifeDayRepository(HiveDatabase.lifeDayBox).read(today);
      expect(day.checkIn(CheckInPeriod.morning).started, isTrue);
      expect(day.checkIn(CheckInPeriod.morning).completed, isFalse);
      expect(day.checkIn(CheckInPeriod.evening).completed, isTrue);
      expect(tester.takeException(), isNull);
      await tester.runAsync(() => HiveDatabase.lifeDayBox.clear());
    },
  );

  testWidgets('Journal creates, edits, and searches an entry', (tester) async {
    tester.view.physicalSize = const Size(400, 880);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = await _onboardedPreferences();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MindspaceApp(),
      ),
    );
    await tester.pumpAndSettle();
    await _openTab(tester, 'Journal');
    await tester.tap(find.text('Daily Journal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Entry'));
    await tester.pumpAndSettle();
    final reflection = find.byType(TextFormField).first;
    expect(tester.getTopLeft(reflection).dy, lessThan(200));
    await tester.enterText(reflection, 'A quiet walk');
    await _tapAndWrite(tester, find.text('Save'), HiveDatabase.journalBox);

    await tester.tap(find.text('A quiet walk'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'A quiet walk in the park',
    );
    await _tapAndWrite(tester, find.text('Save'), HiveDatabase.journalBox);
    expect(
      HiveDatabase.journalBox.values.single.content,
      'A quiet walk in the park',
    );
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'unmatched');
    await tester.pumpAndSettle();
    expect(find.text('No matching entries'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search and filters'));
    await tester.pumpAndSettle();
    expect(find.text('A quiet walk in the park'), findsOneWidget);
    await tester.runAsync(() => HiveDatabase.journalBox.clear());
  });

  testWidgets(
    'Account creation calls token registration and sync through existing controllers',
    (tester) async {
      final prefs = await _onboardedPreferences();
      final sync = _TestSyncService();
      final notifications = _TestNotificationService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            authControllerProvider.overrideWith(_TestAuthController.new),
            firestoreSyncServiceProvider.overrideWithValue(sync),
            notificationServiceProvider.overrideWithValue(notifications),
          ],
          child: const MindspaceApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign In / Create Account'));
      await tester.pumpAndSettle();
      final accountScroll = find
          .descendant(
            of: find.byType(AuthScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text("Don't have an account? Create one"),
        160,
        scrollable: accountScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text("Don't have an account? Create one"));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Test account');
      await tester.enterText(fields.at(1), 'test@example.invalid');
      await tester.enterText(fields.at(2), 'test-password');
      final submit = find.widgetWithText(FilledButton, 'Create Account');
      await tester.scrollUntilVisible(submit, 120, scrollable: accountScroll);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(notifications.syncCalls, 1);
      expect(sync.calls, 1);
      expect(prefs.getString('mindspace_user_name'), 'Test account');
      expect(find.text('Profile & Settings'), findsOneWidget);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MindspaceApp)),
        listen: false,
      );
      sync.shouldFail = true;
      expect(
        await container.read(syncControllerProvider.notifier).syncNow(),
        isFalse,
      );
      expect(
        container.read(syncControllerProvider).error,
        contains('Sync failed'),
      );
    },
  );
}

Future<SharedPreferences> _onboardedPreferences() async {
  SharedPreferences.setMockInitialValues({'mindspace_onboarding_done': true});
  return SharedPreferences.getInstance();
}

Future<void> _openDateOptions(WidgetTester tester, DateTime date) async {
  final button = find.text(AppDateUtils.formatFullDate(date));
  await tester.scrollUntilVisible(button, -180);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AppBottomNavigation),
      matching: find.byTooltip(label),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapAndWrite(
  WidgetTester tester,
  Finder button,
  Box<dynamic> box,
) async {
  var written = false;
  await tester.runAsync(() async {
    box.watch().take(1).listen((_) => written = true);
    await tester.tap(button);
  });
  final timer = Stopwatch()..start();
  while (!written && timer.elapsed < const Duration(seconds: 5)) {
    await tester.pump(const Duration(milliseconds: 20));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  expect(written, isTrue, reason: 'Tapping $button should save');
  await tester.runAsync(box.flush);
  await tester.pumpAndSettle();
}

class _TestAuthController extends AuthController {
  @override
  Future<bool> signUpWithEmail({
    required String name,
    required String email,
    required String password,
  }) async => true;
}

class _TestNotificationService extends NotificationService {
  int syncCalls = 0;

  @override
  Future<void> syncFcmTokenForCurrentUser() async {
    syncCalls++;
  }
}

class _TestSyncService implements FirestoreSyncService {
  int calls = 0;
  bool shouldFail = false;

  @override
  bool get isSignedIn => false;

  @override
  String? get currentUserId => null;

  @override
  Future<void> syncAll() async {
    calls++;
    if (shouldFail) throw StateError('Offline');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
