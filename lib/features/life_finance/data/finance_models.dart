import 'package:flutter/foundation.dart';

const supportedCurrencies = ['INR', 'USD', 'EUR', 'GBP'];

String currencySymbol(String code) => switch (code.toUpperCase()) {
  'INR' => '₹',
  'USD' => '\$',
  'EUR' => '€',
  'GBP' => '£',
  _ => '$code ',
};

/// Formats integer minor units (e.g. paise/cents) without floating-point drift.
String formatMoney(int minorUnits, String currencyCode) {
  final sign = minorUnits < 0 ? '-' : '';
  final abs = minorUnits.abs();
  final major = abs ~/ 100;
  final minor = (abs % 100).toString().padLeft(2, '0');
  return '$sign${currencySymbol(currencyCode)}$major.$minor';
}

/// Parses a decimal string like "125.50" into exact integer minor units (12550).
/// Returns null on invalid or negative input.
int? parseMinorUnits(String input) {
  final trimmed = input.trim();
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(trimmed);
  if (match == null) return null;
  final major = int.parse(match.group(1)!);
  final minorRaw = match.group(2) ?? '';
  final minor = int.parse(minorRaw.padRight(2, '0'));
  return major * 100 + minor;
}

enum TransactionType {
  expense('Expense'),
  income('Income');

  const TransactionType(this.label);
  final String label;
}

enum FinanceCategory {
  food('Food & Dining'),
  transport('Transport'),
  housing('Housing & Bills'),
  health('Health'),
  education('Education'),
  entertainment('Entertainment'),
  shopping('Shopping'),
  salary('Salary'),
  freelance('Freelance'),
  other('Other');

  const FinanceCategory(this.label);
  final String label;
}

@immutable
class CurrencySummary {
  const CurrencySummary({
    required this.currencyCode,
    this.incomeMinor = 0,
    this.expenseMinor = 0,
    this.transactionCount = 0,
  });

  final String currencyCode;
  final int incomeMinor;
  final int expenseMinor;
  final int transactionCount;

  int get netMinor => incomeMinor - expenseMinor;

  /// Groups transactions strictly by currency code. Never aggregates across currencies.
  static Map<String, CurrencySummary> groupByCurrency(
    Iterable<FinanceTransaction> transactions, {
    String? monthKey,
  }) {
    final map = <String, CurrencySummary>{};
    for (final tx in transactions) {
      if (monthKey != null && !tx.dayKey.startsWith(monthKey)) continue;
      final existing =
          map[tx.currencyCode] ?? CurrencySummary(currencyCode: tx.currencyCode);
      map[tx.currencyCode] = CurrencySummary(
        currencyCode: tx.currencyCode,
        incomeMinor: existing.incomeMinor +
            (tx.type == TransactionType.income ? tx.amountMinor : 0),
        expenseMinor: existing.expenseMinor +
            (tx.type == TransactionType.expense ? tx.amountMinor : 0),
        transactionCount: existing.transactionCount + 1,
      );
    }
    return map;
  }
}

@immutable
class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.dayKey,
    required this.type,
    required this.category,
    required this.title,
    required this.amountMinor,
    required this.currencyCode,
    this.note,
    required this.recordedAt,
  });

  final String id;
  final String dayKey;
  final TransactionType type;
  final FinanceCategory category;
  final String title;
  final int amountMinor;
  final String currencyCode;
  final String? note;
  final DateTime recordedAt;

  factory FinanceTransaction.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown transaction version');
    }
    return FinanceTransaction(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      type: TransactionType.values.byName(map['type'] as String),
      category: FinanceCategory.values.byName(map['category'] as String),
      title: map['title'] as String,
      amountMinor: map['amountMinor'] as int,
      currencyCode: map['currencyCode'] as String,
      note: map['note'] as String?,
      recordedAt: map['recordedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'type': type.name,
    'category': category.name,
    'title': title,
    'amountMinor': amountMinor,
    'currencyCode': currencyCode,
    'note': note,
    'recordedAt': recordedAt,
  };
}

@immutable
class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.monthKey,
    required this.category,
    required this.limitMinor,
    required this.currencyCode,
  });

  final String id;
  final String monthKey;
  final FinanceCategory category;
  final int limitMinor;
  final String currencyCode;

  factory BudgetItem.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown budget version');
    }
    return BudgetItem(
      id: map['id'] as String,
      monthKey: map['monthKey'] as String,
      category: FinanceCategory.values.byName(map['category'] as String),
      limitMinor: map['limitMinor'] as int,
      currencyCode: map['currencyCode'] as String,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'monthKey': monthKey,
    'category': category.name,
    'limitMinor': limitMinor,
    'currencyCode': currencyCode,
  };
}

@immutable
class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.title,
    required this.targetMinor,
    this.savedMinor = 0,
    required this.currencyCode,
    this.isEmergencyFund = false,
  });

  final String id;
  final String title;
  final int targetMinor;
  final int savedMinor;
  final String currencyCode;
  final bool isEmergencyFund;

  double get progress =>
      targetMinor <= 0 ? 0 : (savedMinor / targetMinor).clamp(0.0, 1.0);

  SavingsGoal copyWith({int? savedMinor}) => SavingsGoal(
    id: id,
    title: title,
    targetMinor: targetMinor,
    savedMinor: savedMinor ?? this.savedMinor,
    currencyCode: currencyCode,
    isEmergencyFund: isEmergencyFund,
  );

  factory SavingsGoal.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown savings goal version');
    }
    return SavingsGoal(
      id: map['id'] as String,
      title: map['title'] as String,
      targetMinor: map['targetMinor'] as int,
      savedMinor: map['savedMinor'] as int? ?? 0,
      currencyCode: map['currencyCode'] as String,
      isEmergencyFund: map['isEmergencyFund'] as bool? ?? false,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'title': title,
    'targetMinor': targetMinor,
    'savedMinor': savedMinor,
    'currencyCode': currencyCode,
    'isEmergencyFund': isEmergencyFund,
  };
}

@immutable
class PlannedPurchase {
  const PlannedPurchase({
    required this.id,
    required this.title,
    required this.estimatedMinor,
    required this.currencyCode,
    this.purchased = false,
    this.reflection,
  });

  final String id;
  final String title;
  final int estimatedMinor;
  final String currencyCode;
  final bool purchased;
  final String? reflection;

  PlannedPurchase copyWith({bool? purchased, String? reflection}) =>
      PlannedPurchase(
        id: id,
        title: title,
        estimatedMinor: estimatedMinor,
        currencyCode: currencyCode,
        purchased: purchased ?? this.purchased,
        reflection: reflection ?? this.reflection,
      );

  factory PlannedPurchase.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown planned purchase version');
    }
    return PlannedPurchase(
      id: map['id'] as String,
      title: map['title'] as String,
      estimatedMinor: map['estimatedMinor'] as int,
      currencyCode: map['currencyCode'] as String,
      purchased: map['purchased'] as bool? ?? false,
      reflection: map['reflection'] as String?,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'title': title,
    'estimatedMinor': estimatedMinor,
    'currencyCode': currencyCode,
    'purchased': purchased,
    'reflection': reflection,
  };
}

@immutable
class RelationshipActivity {
  const RelationshipActivity({
    required this.id,
    required this.dayKey,
    required this.personOrGroup,
    required this.activity,
    this.note,
    required this.recordedAt,
  });

  final String id;
  final String dayKey;
  final String personOrGroup;
  final String activity;
  final String? note;
  final DateTime recordedAt;

  factory RelationshipActivity.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown relationship version');
    }
    return RelationshipActivity(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      personOrGroup: map['personOrGroup'] as String,
      activity: map['activity'] as String,
      note: map['note'] as String?,
      recordedAt: map['recordedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'personOrGroup': personOrGroup,
    'activity': activity,
    'note': note,
    'recordedAt': recordedAt,
  };
}

@immutable
class MemoryItem {
  const MemoryItem({
    required this.id,
    required this.dayKey,
    required this.title,
    required this.story,
    required this.recordedAt,
  });

  final String id;
  final String dayKey;
  final String title;
  final String story;
  final DateTime recordedAt;

  factory MemoryItem.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown memory version');
    }
    return MemoryItem(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      title: map['title'] as String,
      story: map['story'] as String,
      recordedAt: map['recordedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'title': title,
    'story': story,
    'recordedAt': recordedAt,
  };
}

@immutable
class PersonalAchievement {
  const PersonalAchievement({
    required this.id,
    required this.dayKey,
    required this.title,
    this.reflection,
    required this.recordedAt,
  });

  final String id;
  final String dayKey;
  final String title;
  final String? reflection;
  final DateTime recordedAt;

  factory PersonalAchievement.fromMap(Map map) {
    if (map['version'] != 1) {
      throw const FormatException('Unknown achievement version');
    }
    return PersonalAchievement(
      id: map['id'] as String,
      dayKey: map['dayKey'] as String,
      title: map['title'] as String,
      reflection: map['reflection'] as String?,
      recordedAt: map['recordedAt'] as DateTime,
    );
  }

  Map<String, Object?> toMap() => {
    'version': 1,
    'id': id,
    'dayKey': dayKey,
    'title': title,
    'reflection': reflection,
    'recordedAt': recordedAt,
  };
}
