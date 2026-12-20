import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/finance_models.dart';
import '../../providers/finance_provider.dart';

class FinanceHubScreen extends ConsumerWidget {
  const FinanceHubScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final monthKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';
    final todayKey = AppDateUtils.dayKey(now);
    final currency = ref.watch(defaultCurrencyProvider);

    return DefaultTabController(
      length: 4,
      initialIndex: initialTab.clamp(0, 3),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Financial wellness'),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Default currency',
              initialValue: currency,
              icon: Text(
                currency,
                style: Theme.of(context).textTheme.labelLarge,
              ),
              onSelected: (code) => updateFinance(
                ref,
                (repo) => repo.setDefaultCurrency(code),
              ),
              itemBuilder: (_) => [
                for (final code in supportedCurrencies)
                  PopupMenuItem(value: code, child: Text(code)),
              ],
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Overview'),
              Tab(text: 'Budgets'),
              Tab(text: 'Savings'),
              Tab(text: 'Planned'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OverviewTab(monthKey: monthKey, todayKey: todayKey, currency: currency),
            _BudgetsTab(monthKey: monthKey, currency: currency),
            _SavingsTab(currency: currency),
            _PlannedTab(currency: currency),
          ],
        ),
      ),
    );
  }
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab({
    required this.monthKey,
    required this.todayKey,
    required this.currency,
  });

  final String monthKey;
  final String todayKey;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaries = ref.watch(summariesByCurrencyProvider(monthKey));
    final transactions = ref
        .watch(transactionsProvider)
        .where((tx) => tx.dayKey.startsWith(monthKey))
        .toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_tx',
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _AddTransactionSheet(
            dayKey: todayKey,
            defaultCurrency: currency,
          ),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Entry'),
      ),
      body: ListView(
        padding: AppDimensions.pagePadding.copyWith(bottom: 96),
        children: [
          SectionHeader(title: 'Summary · $monthKey'),
          if (summaries.isEmpty)
            const AppCard(
              child: Text(
                'No transactions recorded this month. Totals are grouped strictly by currency.',
              ),
            )
          else
            for (final summary in summaries.values)
              Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.currencyCode,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.xs),
                      Text(
                        'Net: ${formatMoney(summary.netMinor, summary.currencyCode)}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: AppDimensions.xs),
                      Text(
                        'Income ${formatMoney(summary.incomeMinor, summary.currencyCode)} · '
                        'Expenses ${formatMoney(summary.expenseMinor, summary.currencyCode)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Transactions'),
          if (transactions.isEmpty)
            const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No entries yet',
              subtitle: 'Log expenses or income using exact currency amounts.',
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < transactions.length; i++) ...[
                    ListTile(
                      leading: Icon(
                        transactions[i].type == TransactionType.income
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                      ),
                      title: Text(transactions[i].title),
                      subtitle: Text(
                        '${transactions[i].category.label} · ${transactions[i].dayKey}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            formatMoney(
                              transactions[i].type == TransactionType.expense
                                  ? -transactions[i].amountMinor
                                  : transactions[i].amountMinor,
                              transactions[i].currencyCode,
                            ),
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          IconButton(
                            tooltip: 'Delete entry',
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => updateFinance(
                              ref,
                              (repo) =>
                                  repo.deleteTransaction(transactions[i].id),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < transactions.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AddTransactionSheet extends ConsumerStatefulWidget {
  const _AddTransactionSheet({
    required this.dayKey,
    required this.defaultCurrency,
  });

  final String dayKey;
  final String defaultCurrency;

  @override
  ConsumerState<_AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<_AddTransactionSheet> {
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  TransactionType _type = TransactionType.expense;
  FinanceCategory _category = FinanceCategory.food;
  late String _currency = widget.defaultCurrency;
  String? _error;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.lg,
        0,
        AppDimensions.lg,
        bottom + AppDimensions.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Add transaction',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.md),
            SegmentedButton<TransactionType>(
              segments: [
                for (final t in TransactionType.values)
                  ButtonSegment(value: t, label: Text(t.label)),
              ],
              selected: {_type},
              onSelectionChanged: (set) => setState(() => _type = set.first),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: AppDimensions.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount (e.g. 125.50)',
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                DropdownButton<String>(
                  value: _currency,
                  items: [
                    for (final c in supportedCurrencies)
                      DropdownMenuItem(value: c, child: Text(c)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _currency = v);
                  },
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            DropdownButtonFormField<FinanceCategory>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final cat in FinanceCategory.values)
                  DropdownMenuItem(value: cat, child: Text(cat.label)),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _category = v);
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: AppDimensions.xs),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: AppDimensions.md),
            FilledButton(onPressed: _submit, child: const Text('Save entry')),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final minor = parseMinorUnits(_amountCtrl.text);
    if (title.isEmpty) {
      setState(() => _error = 'Enter a title.');
      return;
    }
    if (minor == null) {
      setState(() => _error = 'Enter a valid amount (up to 2 decimal places).');
      return;
    }
    setState(() => _error = null);
    try {
      await updateFinance(
        ref,
        (repo) => repo.saveTransaction(
          FinanceTransaction(
            id: const Uuid().v4(),
            dayKey: widget.dayKey,
            type: _type,
            category: _category,
            title: title,
            amountMinor: minor,
            currencyCode: _currency,
            recordedAt: DateTime.now(),
          ),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save entry.');
    }
  }
}

class _BudgetsTab extends ConsumerWidget {
  const _BudgetsTab({required this.monthKey, required this.currency});
  final String monthKey;
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref
        .watch(budgetsProvider)
        .where((b) => b.monthKey == monthKey)
        .toList();
    final transactions = ref
        .watch(transactionsProvider)
        .where((tx) => tx.dayKey.startsWith(monthKey))
        .toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_budget',
        onPressed: () => _addBudget(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Budget'),
      ),
      body: budgets.isEmpty
          ? const EmptyState(
              icon: Icons.pie_chart_outline_rounded,
              title: 'No budgets set',
              subtitle: 'Set monthly category spending limits.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: budgets.length,
              itemBuilder: (context, i) {
                final b = budgets[i];
                final spentMinor = transactions
                    .where(
                      (tx) =>
                          tx.type == TransactionType.expense &&
                          tx.category == b.category &&
                          tx.currencyCode == b.currencyCode,
                    )
                    .fold<int>(0, (sum, tx) => sum + tx.amountMinor);
                final ratio = (spentMinor / b.limitMinor).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${b.category.label} (${b.currencyCode})',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => updateFinance(
                                ref,
                                (repo) => repo.deleteBudget(b.id),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${formatMoney(spentMinor, b.currencyCode)} / '
                          '${formatMoney(b.limitMinor, b.currencyCode)}',
                        ),
                        const SizedBox(height: AppDimensions.xs),
                        LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _addBudget(BuildContext context, WidgetRef ref) async {
    var category = FinanceCategory.food;
    final limitCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Monthly budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<FinanceCategory>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final cat in FinanceCategory.values)
                    DropdownMenuItem(value: cat, child: Text(cat.label)),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => category = v);
                },
              ),
              TextField(
                controller: limitCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: 'Limit ($currency)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final limitMinor = parseMinorUnits(limitCtrl.text);
    limitCtrl.dispose();
    if (ok == true && limitMinor != null && limitMinor > 0) {
      await updateFinance(
        ref,
        (repo) => repo.saveBudget(
          BudgetItem(
            id: const Uuid().v4(),
            monthKey: monthKey,
            category: category,
            limitMinor: limitMinor,
            currencyCode: currency,
          ),
        ),
      );
    }
  }
}

class _SavingsTab extends ConsumerWidget {
  const _SavingsTab({required this.currency});
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(savingsGoalsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_savings',
        onPressed: () => _addSavings(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Goal'),
      ),
      body: goals.isEmpty
          ? const EmptyState(
              icon: Icons.savings_outlined,
              title: 'No savings goals',
              subtitle: 'Track emergency funds and savings targets.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: goals.length,
              itemBuilder: (context, i) {
                final g = goals[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                g.isEmergencyFund
                                    ? '${g.title} · Emergency fund'
                                    : g.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Add deposit',
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: () => _deposit(context, ref, g),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => updateFinance(
                                ref,
                                (repo) => repo.deleteSavingsGoal(g.id),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${formatMoney(g.savedMinor, g.currencyCode)} / '
                          '${formatMoney(g.targetMinor, g.currencyCode)}',
                        ),
                        const SizedBox(height: AppDimensions.xs),
                        LinearProgressIndicator(
                          value: g.progress,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _addSavings(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    var emergency = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New savings goal'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: targetCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: 'Target ($currency)'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: emergency,
                title: const Text('Emergency fund'),
                onChanged: (v) =>
                    setDialogState(() => emergency = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final target = parseMinorUnits(targetCtrl.text);
    final title = titleCtrl.text.trim();
    titleCtrl.dispose();
    targetCtrl.dispose();
    if (ok == true && title.isNotEmpty && target != null && target > 0) {
      await updateFinance(
        ref,
        (repo) => repo.saveSavingsGoal(
          SavingsGoal(
            id: const Uuid().v4(),
            title: title,
            targetMinor: target,
            currencyCode: currency,
            isEmergencyFund: emergency,
          ),
        ),
      );
    }
  }

  Future<void> _deposit(
    BuildContext context,
    WidgetRef ref,
    SavingsGoal goal,
  ) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add to ${goal.title}'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Amount (${goal.currencyCode})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    final added = parseMinorUnits(ctrl.text);
    ctrl.dispose();
    if (ok == true && added != null && added > 0) {
      await updateFinance(
        ref,
        (repo) => repo.saveSavingsGoal(
          goal.copyWith(savedMinor: goal.savedMinor + added),
        ),
      );
    }
  }
}

class _PlannedTab extends ConsumerWidget {
  const _PlannedTab({required this.currency});
  final String currency;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(plannedPurchasesProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_planned',
        onPressed: () => _addPlanned(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Plan'),
      ),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'No planned purchases',
              subtitle: 'Plan larger purchases thoughtfully before buying.',
            )
          : ListView.builder(
              padding: AppDimensions.pagePadding.copyWith(bottom: 96),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final item = items[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                  child: AppCard(
                    padding: EdgeInsets.zero,
                    child: CheckboxListTile(
                      value: item.purchased,
                      title: Text(
                        item.title,
                        style: TextStyle(
                          decoration: item.purchased
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        formatMoney(item.estimatedMinor, item.currencyCode),
                      ),
                      onChanged: (_) => updateFinance(
                        ref,
                        (repo) => repo.savePlannedPurchase(
                          item.copyWith(purchased: !item.purchased),
                        ),
                      ),
                      secondary: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => updateFinance(
                          ref,
                          (repo) => repo.deletePlannedPurchase(item.id),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _addPlanned(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Planned purchase'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Item'),
            ),
            TextField(
              controller: costCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Estimated cost ($currency)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final minor = parseMinorUnits(costCtrl.text);
    final title = titleCtrl.text.trim();
    titleCtrl.dispose();
    costCtrl.dispose();
    if (ok == true && title.isNotEmpty && minor != null) {
      await updateFinance(
        ref,
        (repo) => repo.savePlannedPurchase(
          PlannedPurchase(
            id: const Uuid().v4(),
            title: title,
            estimatedMinor: minor,
            currencyCode: currency,
          ),
        ),
      );
    }
  }
}
