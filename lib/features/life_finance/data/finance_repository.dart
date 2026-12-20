import 'package:hive/hive.dart';

import 'finance_models.dart';

/// Local-only Hive repository for Phase 4 finance & personal life records.
class FinanceRepository {
  FinanceRepository(this._box);

  final Box<Map> _box;
  bool _clearing = false;

  static const _txPrefix = 'tx:';
  static const _budgetPrefix = 'budget:';
  static const _savingsPrefix = 'savings:';
  static const _plannedPrefix = 'planned:';
  static const _relPrefix = 'rel:';
  static const _memoryPrefix = 'memory:';
  static const _achPrefix = 'ach:';
  static const _currencyKey = 'pref:currency';

  void _ensureWritable() {
    if (_clearing) throw StateError('Data erase is in progress');
  }

  void _validateCurrency(String code) {
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(code)) {
      throw ArgumentError.value(code, 'currencyCode', 'Use a 3-letter ISO code');
    }
  }

  // ---- Preferred currency ----
  String getDefaultCurrency() {
    final raw = _box.get(_currencyKey);
    return (raw?['code'] as String?) ?? 'INR';
  }

  Future<void> setDefaultCurrency(String code) async {
    _ensureWritable();
    final upper = code.toUpperCase();
    _validateCurrency(upper);
    await _box.put(_currencyKey, {'version': 1, 'code': upper});
  }

  // ---- Transactions ----
  List<FinanceTransaction> getAllTransactions() {
    return _readByPrefix(_txPrefix, FinanceTransaction.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveTransaction(FinanceTransaction tx) async {
    _ensureWritable();
    if (tx.title.trim().isEmpty || tx.title.length > 100) {
      throw ArgumentError('Title must be 1-100 characters');
    }
    if (tx.amountMinor < 0) {
      throw ArgumentError('Amount cannot be negative');
    }
    _validateCurrency(tx.currencyCode);
    await _box.put('$_txPrefix${tx.id}', tx.toMap());
  }

  Future<void> deleteTransaction(String id) async {
    _ensureWritable();
    await _box.delete('$_txPrefix$id');
  }

  // ---- Budgets ----
  List<BudgetItem> getBudgets() =>
      _readByPrefix(_budgetPrefix, BudgetItem.fromMap);

  Future<void> saveBudget(BudgetItem budget) async {
    _ensureWritable();
    if (budget.limitMinor <= 0) {
      throw ArgumentError('Budget limit must be positive');
    }
    _validateCurrency(budget.currencyCode);
    await _box.put('$_budgetPrefix${budget.id}', budget.toMap());
  }

  Future<void> deleteBudget(String id) async {
    _ensureWritable();
    await _box.delete('$_budgetPrefix$id');
  }

  // ---- Savings Goals ----
  List<SavingsGoal> getSavingsGoals() =>
      _readByPrefix(_savingsPrefix, SavingsGoal.fromMap);

  Future<void> saveSavingsGoal(SavingsGoal goal) async {
    _ensureWritable();
    if (goal.title.trim().isEmpty) {
      throw ArgumentError('Goal title is required');
    }
    if (goal.targetMinor <= 0 || goal.savedMinor < 0) {
      throw ArgumentError('Invalid savings amount');
    }
    _validateCurrency(goal.currencyCode);
    await _box.put('$_savingsPrefix${goal.id}', goal.toMap());
  }

  Future<void> deleteSavingsGoal(String id) async {
    _ensureWritable();
    await _box.delete('$_savingsPrefix$id');
  }

  // ---- Planned Purchases ----
  List<PlannedPurchase> getPlannedPurchases() =>
      _readByPrefix(_plannedPrefix, PlannedPurchase.fromMap);

  Future<void> savePlannedPurchase(PlannedPurchase item) async {
    _ensureWritable();
    if (item.title.trim().isEmpty) {
      throw ArgumentError('Title is required');
    }
    if (item.estimatedMinor < 0) {
      throw ArgumentError('Estimated cost cannot be negative');
    }
    _validateCurrency(item.currencyCode);
    await _box.put('$_plannedPrefix${item.id}', item.toMap());
  }

  Future<void> deletePlannedPurchase(String id) async {
    _ensureWritable();
    await _box.delete('$_plannedPrefix$id');
  }

  // ---- Relationships ----
  List<RelationshipActivity> getRelationshipActivities() {
    return _readByPrefix(_relPrefix, RelationshipActivity.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveRelationshipActivity(RelationshipActivity item) async {
    _ensureWritable();
    if (item.personOrGroup.trim().isEmpty || item.activity.trim().isEmpty) {
      throw ArgumentError('Person and activity are required');
    }
    await _box.put('$_relPrefix${item.id}', item.toMap());
  }

  Future<void> deleteRelationshipActivity(String id) async {
    _ensureWritable();
    await _box.delete('$_relPrefix$id');
  }

  // ---- Memories ----
  List<MemoryItem> getMemories() {
    return _readByPrefix(_memoryPrefix, MemoryItem.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveMemory(MemoryItem item) async {
    _ensureWritable();
    if (item.title.trim().isEmpty || item.story.trim().isEmpty) {
      throw ArgumentError('Title and story are required');
    }
    await _box.put('$_memoryPrefix${item.id}', item.toMap());
  }

  Future<void> deleteMemory(String id) async {
    _ensureWritable();
    await _box.delete('$_memoryPrefix$id');
  }

  // ---- Personal Achievements ----
  List<PersonalAchievement> getAchievements() {
    return _readByPrefix(_achPrefix, PersonalAchievement.fromMap)
      ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
  }

  Future<void> saveAchievement(PersonalAchievement item) async {
    _ensureWritable();
    if (item.title.trim().isEmpty) {
      throw ArgumentError('Achievement title is required');
    }
    await _box.put('$_achPrefix${item.id}', item.toMap());
  }

  Future<void> deleteAchievement(String id) async {
    _ensureWritable();
    await _box.delete('$_achPrefix$id');
  }

  Future<void> duringErase(Future<void> Function() erase) async {
    _clearing = true;
    try {
      await erase();
    } finally {
      _clearing = false;
    }
  }

  List<T> _readByPrefix<T>(String prefix, T Function(Map map) parse) {
    final items = <T>[];
    for (final key in _box.keys) {
      if (key is String && key.startsWith(prefix)) {
        final raw = _box.get(key);
        if (raw != null) items.add(parse(raw));
      }
    }
    return items;
  }
}
