import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/core/theme/app_theme.dart';
import 'package:mindspace/core/utils/date_utils.dart';
import 'package:mindspace/features/life_finance/data/finance_models.dart';
import 'package:mindspace/features/life_finance/data/finance_repository.dart';
import 'package:mindspace/features/life_finance/presentation/screens/finance_hub_screen.dart';
import 'package:mindspace/features/life_finance/presentation/screens/personal_life_screen.dart';
import 'package:mindspace/features/life_finance/providers/finance_provider.dart';

void main() {
  late Directory tempDir;
  late FinanceRepository repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p4_widget_');
    Hive.init(tempDir.path);
    await HiveDatabase.openLifeBoxes();
    repo = FinanceRepository(HiveDatabase.financeBox);
    final now = DateTime.now();
    final key = AppDateUtils.dayKey(now);
    await repo.saveTransaction(
      FinanceTransaction(
        id: 't1',
        dayKey: key,
        type: TransactionType.expense,
        category: FinanceCategory.food,
        title: 'Groceries',
        amountMinor: 150000,
        currencyCode: 'INR',
        recordedAt: now,
      ),
    );
    await repo.saveTransaction(
      FinanceTransaction(
        id: 't2',
        dayKey: key,
        type: TransactionType.income,
        category: FinanceCategory.freelance,
        title: 'Design gig',
        amountMinor: 20000,
        currencyCode: 'USD',
        recordedAt: now,
      ),
    );
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  testWidgets('FinanceHubScreen keeps INR and USD summaries separate', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [financeRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const FinanceHubScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Net: -₹1500.00'), findsOneWidget);
    expect(find.text('Net: \$200.00'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Design gig'), findsOneWidget);
  });

  testWidgets('PersonalLifeScreen renders tabs and empty state in dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [financeRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const PersonalLifeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Relationships'), findsOneWidget);
    expect(find.text('Memories'), findsOneWidget);
    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('No relationship logs'), findsOneWidget);
  });
}
