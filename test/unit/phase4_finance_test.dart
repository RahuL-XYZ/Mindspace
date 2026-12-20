import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mindspace/core/database/hive_database.dart';
import 'package:mindspace/features/life_finance/data/finance_models.dart';
import 'package:mindspace/features/life_finance/data/finance_repository.dart';

void main() {
  late Directory tempDir;
  late Box<Map> box;
  late FinanceRepository repo;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mindspace_p4_');
    Hive.init(tempDir.path);
    box = await Hive.openBox<Map>(HiveDatabase.financeBoxName);
    repo = FinanceRepository(box);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  test('exact minor-unit parsing and formatting avoid floating-point drift', () {
    expect(parseMinorUnits('0.10'), 10);
    expect(parseMinorUnits('0.20'), 20);
    expect(parseMinorUnits('125.5'), 12550);
    expect(parseMinorUnits('100'), 10000);
    expect(parseMinorUnits('-5.00'), isNull);
    expect(parseMinorUnits('12.345'), isNull);

    expect(formatMoney(10 + 20, 'INR'), '₹0.30');
    expect(formatMoney(-12550, 'USD'), '-\$125.50');
    expect(formatMoney(9900, 'EUR'), '€99.00');
  });

  test('summaries group strictly by currency and filter by month', () async {
    final dec = DateTime(2026, 12, 20, 12);
    final nov = DateTime(2026, 11, 15, 12);
    await repo.saveTransaction(
      FinanceTransaction(
        id: 't1',
        dayKey: '2026-12-20',
        type: TransactionType.income,
        category: FinanceCategory.salary,
        title: 'Salary',
        amountMinor: 5000000,
        currencyCode: 'INR',
        recordedAt: dec,
      ),
    );
    await repo.saveTransaction(
      FinanceTransaction(
        id: 't2',
        dayKey: '2026-12-20',
        type: TransactionType.expense,
        category: FinanceCategory.food,
        title: 'Dinner',
        amountMinor: 120050,
        currencyCode: 'INR',
        recordedAt: dec,
      ),
    );
    await repo.saveTransaction(
      FinanceTransaction(
        id: 't3',
        dayKey: '2026-12-19',
        type: TransactionType.expense,
        category: FinanceCategory.education,
        title: 'Course',
        amountMinor: 4999,
        currencyCode: 'USD',
        recordedAt: dec,
      ),
    );
    await repo.saveTransaction(
      FinanceTransaction(
        id: 't4',
        dayKey: '2026-11-15',
        type: TransactionType.expense,
        category: FinanceCategory.transport,
        title: 'Flight',
        amountMinor: 800000,
        currencyCode: 'INR',
        recordedAt: nov,
      ),
    );

    final decSummary = CurrencySummary.groupByCurrency(
      repo.getAllTransactions(),
      monthKey: '2026-12',
    );
    expect(decSummary.keys, containsAll(['INR', 'USD']));
    expect(decSummary['INR']!.incomeMinor, 5000000);
    expect(decSummary['INR']!.expenseMinor, 120050);
    expect(decSummary['INR']!.netMinor, 4879950);
    expect(decSummary['USD']!.expenseMinor, 4999);
    expect(decSummary['USD']!.netMinor, -4999);
  });

  test('repository rejects negative amounts and invalid currency codes', () async {
    await expectLater(
      repo.saveTransaction(
        FinanceTransaction(
          id: 'bad1',
          dayKey: '2026-12-20',
          type: TransactionType.expense,
          category: FinanceCategory.other,
          title: 'Bad',
          amountMinor: -10,
          currencyCode: 'INR',
          recordedAt: DateTime(2026, 12, 20),
        ),
      ),
      throwsArgumentError,
    );
    await expectLater(
      repo.setDefaultCurrency('us'),
      throwsArgumentError,
    );
  });

  test('savings, budgets, planned purchases, and personal life persist across reopen', () async {
    await repo.saveSavingsGoal(
      const SavingsGoal(
        id: 's1',
        title: 'Buffer',
        targetMinor: 100000,
        savedMinor: 25000,
        currencyCode: 'INR',
        isEmergencyFund: true,
      ),
    );
    await repo.saveBudget(
      const BudgetItem(
        id: 'b1',
        monthKey: '2026-12',
        category: FinanceCategory.food,
        limitMinor: 500000,
        currencyCode: 'INR',
      ),
    );
    await repo.savePlannedPurchase(
      const PlannedPurchase(
        id: 'p1',
        title: 'Running shoes',
        estimatedMinor: 600000,
        currencyCode: 'INR',
      ),
    );
    await repo.saveRelationshipActivity(
      RelationshipActivity(
        id: 'r1',
        dayKey: '2026-12-20',
        personOrGroup: 'Family',
        activity: 'Sunday lunch',
        recordedAt: DateTime(2026, 12, 20),
      ),
    );
    await repo.saveMemory(
      MemoryItem(
        id: 'm1',
        dayKey: '2026-12-20',
        title: 'Evening walk',
        story: 'Clear sky and calm breeze.',
        recordedAt: DateTime(2026, 12, 20),
      ),
    );
    await repo.saveAchievement(
      PersonalAchievement(
        id: 'a1',
        dayKey: '2026-12-20',
        title: 'Shipped Phase 4',
        recordedAt: DateTime(2026, 12, 20),
      ),
    );

    await box.close();
    box = await Hive.openBox<Map>(HiveDatabase.financeBoxName);
    repo = FinanceRepository(box);

    expect(repo.getSavingsGoals().single.progress, closeTo(0.25, 0.001));
    expect(repo.getBudgets(), hasLength(1));
    expect(repo.getPlannedPurchases().single.title, 'Running shoes');
    expect(repo.getRelationshipActivities().single.personOrGroup, 'Family');
    expect(repo.getMemories().single.title, 'Evening walk');
    expect(repo.getAchievements().single.title, 'Shipped Phase 4');
  });
}
