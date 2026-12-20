import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/features/wellness/data/wellness_models.dart';
import 'package:mindspace/features/wellness/data/wellness_repository.dart';
import 'package:mindspace/features/wellness/presentation/screens/body_measurements_screen.dart';
import 'package:mindspace/features/wellness/presentation/screens/nutrition_screen.dart';
import 'package:mindspace/features/wellness/providers/wellness_provider.dart';

void main() {
  late Directory tempDir;
  late WellnessRepository repo;
  late DateTime now;
  late String key;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p2_widget_');
    Hive.init(tempDir.path);
    await HiveDatabase.openLifeBoxes();
    repo = WellnessRepository(HiveDatabase.wellnessBox);
    now = DateTime.now();
    key =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    await repo.saveMeal(
      MealEntry(
        id: 'v1',
        dayKey: key,
        type: MealType.breakfast,
        name: 'Egg whites',
        calories: 180,
        provenance: DataProvenance.verified,
        recordedAt: now,
      ),
    );
    await repo.saveMeal(
      MealEntry(
        id: 'e1',
        dayKey: key,
        type: MealType.lunch,
        name: 'Street bowl',
        calories: 520,
        provenance: DataProvenance.estimated,
        recordedAt: now,
      ),
    );
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('NutritionScreen displays verified and estimated totals separately', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wellnessRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: NutritionScreen(day: now),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('700 kcal'), findsOneWidget);
    expect(find.text('180 kcal'), findsWidgets);
    expect(find.text('520 kcal'), findsWidgets);
    expect(find.text('Verified'), findsOneWidget);
    expect(find.text('Estimated'), findsOneWidget);
  });

  testWidgets('BodyMeasurementsScreen labels unrecorded metrics as Not logged', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          wellnessRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const BodyMeasurementsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Not logged'), findsNWidgets(5));
    expect(find.text('No measurements logged'), findsOneWidget);
  });
}
