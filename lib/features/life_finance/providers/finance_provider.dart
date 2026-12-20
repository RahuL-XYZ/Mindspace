import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/hive_database.dart';
import '../data/finance_models.dart';
import '../data/finance_repository.dart';

final financeRepositoryProvider = Provider<FinanceRepository>(
  (ref) => FinanceRepository(HiveDatabase.financeBox),
);

final financeRevisionProvider = StateProvider<int>((ref) => 0);

Future<void> updateFinance(
  WidgetRef ref,
  Future<void> Function(FinanceRepository repo) action,
) async {
  await action(ref.read(financeRepositoryProvider));
  ref.read(financeRevisionProvider.notifier).state++;
}

final defaultCurrencyProvider = Provider<String>((ref) {
  ref.watch(financeRevisionProvider);
  return ref.watch(financeRepositoryProvider).getDefaultCurrency();
});

final transactionsProvider = Provider<List<FinanceTransaction>>((ref) {
  ref.watch(financeRevisionProvider);
  return ref.watch(financeRepositoryProvider).getAllTransactions();
});

final summariesByCurrencyProvider = Provider.autoDispose
    .family<Map<String, CurrencySummary>, String?>((ref, monthKey) {
      final txs = ref.watch(transactionsProvider);
      return CurrencySummary.groupByCurrency(txs, monthKey: monthKey);
    });

final budgetsProvider = Provider<List<BudgetItem>>((ref) {
  ref.watch(financeRevisionProvider);
  return ref.watch(financeRepositoryProvider).getBudgets();
});

final savingsGoalsProvider = Provider<List<SavingsGoal>>((ref) {
  ref.watch(financeRevisionProvider);
  return ref.watch(financeRepositoryProvider).getSavingsGoals();
});

final plannedPurchasesProvider = Provider<List<PlannedPurchase>>((ref) {
  ref.watch(financeRevisionProvider);
  return ref.watch(financeRepositoryProvider).getPlannedPurchases();
});

final relationshipActivitiesProvider = Provider<List<RelationshipActivity>>((
  ref,
) {
  ref.watch(financeRevisionProvider);
  return ref.watch(financeRepositoryProvider).getRelationshipActivities();
});

final memoriesProvider = Provider<List<MemoryItem>>((ref) {
  ref.watch(financeRevisionProvider);
  return ref.watch(financeRepositoryProvider).getMemories();
});

final achievementsProvider = Provider<List<PersonalAchievement>>((ref) {
  ref.watch(financeRevisionProvider);
  return ref.watch(financeRepositoryProvider).getAchievements();
});
