import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/wellness_models.dart';
import '../../providers/wellness_provider.dart';

class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = AppDateUtils.dateOnly(day ?? DateTime.now());
    final key = AppDateUtils.dayKey(date);
    final meals = ref.watch(mealsForDayProvider(key));
    final totals = ref.watch(nutritionTotalsForDayProvider(key));
    final savedMeals = ref.watch(savedMealsProvider);
    final target = ref.watch(wellnessGoalsProvider).dailyCaloriesTarget;
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: MindspaceAppBar(
        title: 'Nutrition',
        actions: [
          IconButton(
            tooltip: 'Calorie goal',
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => _editCalorieGoal(context, ref, target),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddMealSheet(context, ref, key),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log meal'),
      ),
      body: ListView(
        padding: AppDimensions.pagePadding.copyWith(bottom: 96),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppDateUtils.formatShortDate(date),
                  style: text.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  totals.totalCount == 0
                      ? 'Not logged'
                      : '${totals.totalCalories} kcal',
                  style: text.headlineMedium,
                ),
                if (target != null && totals.totalCount > 0) ...[
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    'Goal: $target kcal',
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  LinearProgressIndicator(
                    value: (totals.totalCalories / target).clamp(0.0, 1.0),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ],
                const SizedBox(height: AppDimensions.md),
                Row(
                  children: [
                    Expanded(
                      child: _ProvenanceTile(
                        label: 'Verified',
                        calories: totals.verifiedCalories,
                        count: totals.verifiedCount,
                        icon: Icons.verified_outlined,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: _ProvenanceTile(
                        label: 'Estimated',
                        calories: totals.estimatedCalories,
                        count: totals.estimatedCount,
                        icon: Icons.auto_awesome_outlined,
                      ),
                    ),
                  ],
                ),
                if (totals.totalCount > 0) ...[
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    'Macros: P ${totals.totalProteinG.toStringAsFixed(0)}g · '
                    'C ${totals.totalCarbsG.toStringAsFixed(0)}g · '
                    'F ${totals.totalFatG.toStringAsFixed(0)}g',
                    style: text.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (savedMeals.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.lg),
            const SectionHeader(title: 'Saved meals'),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: savedMeals.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppDimensions.sm),
                itemBuilder: (context, index) {
                  final template = savedMeals[index];
                  return InputChip(
                    avatar: Icon(
                      template.provenance == DataProvenance.verified
                          ? Icons.verified_outlined
                          : Icons.restaurant_outlined,
                      size: 16,
                    ),
                    label: Text('${template.name} (${template.calories})'),
                    onPressed: () => _quickLogSavedMeal(
                      context,
                      ref,
                      key,
                      template,
                    ),
                    onDeleted: () => updateWellness(
                      ref,
                      (repo) => repo.deleteSavedMeal(template.id),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Meals'),
          if (meals.isEmpty)
            const EmptyState(
              icon: Icons.restaurant_menu_outlined,
              title: 'No meals logged',
              subtitle:
                  'Track estimated or verified meals separately for clear history.',
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < meals.length; i++) ...[
                    ListTile(
                      leading: Icon(
                        meals[i].provenance == DataProvenance.verified
                            ? Icons.verified_outlined
                            : Icons.restaurant_outlined,
                      ),
                      title: Text(meals[i].name),
                      subtitle: Text(
                        '${meals[i].type.label} · ${meals[i].provenance.label}'
                        '${_macroSuffix(meals[i])}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${meals[i].calories} kcal',
                            style: text.labelLarge,
                          ),
                          IconButton(
                            tooltip: 'Delete meal',
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => updateWellness(
                              ref,
                              (repo) => repo.deleteMeal(meals[i].id),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < meals.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _macroSuffix(MealEntry meal) {
    final parts = <String>[];
    if (meal.proteinG != null) parts.add('P ${meal.proteinG!.toStringAsFixed(0)}g');
    if (meal.carbsG != null) parts.add('C ${meal.carbsG!.toStringAsFixed(0)}g');
    if (meal.fatG != null) parts.add('F ${meal.fatG!.toStringAsFixed(0)}g');
    return parts.isEmpty ? '' : ' · ${parts.join(' ')}';
  }

  Future<void> _quickLogSavedMeal(
    BuildContext context,
    WidgetRef ref,
    String key,
    SavedMeal template,
  ) async {
    await updateWellness(
      ref,
      (repo) => repo.saveMeal(
        MealEntry(
          id: const Uuid().v4(),
          dayKey: key,
          type: MealType.snack,
          name: template.name,
          calories: template.calories,
          proteinG: template.proteinG,
          carbsG: template.carbsG,
          fatG: template.fatG,
          provenance: template.provenance,
          recordedAt: DateTime.now(),
        ),
      ),
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logged ${template.name}')),
      );
    }
  }

  Future<void> _editCalorieGoal(
    BuildContext context,
    WidgetRef ref,
    int? current,
  ) async {
    final controller = TextEditingController(
      text: current == null ? '' : '$current',
    );
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Daily calorie goal'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: 'Leave empty to clear',
            helperText: '500 to 10,000 kcal',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    final parsed = result.isEmpty ? null : int.tryParse(result);
    if (parsed != null && (parsed < 500 || parsed > 10000)) return;
    final goals = ref.read(wellnessGoalsProvider);
    await updateWellness(
      ref,
      (repo) => repo.saveGoals(
        goals.copyWith(dailyCaloriesTarget: () => parsed),
      ),
    );
  }

  Future<void> _showAddMealSheet(
    BuildContext context,
    WidgetRef ref,
    String key,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _AddMealSheet(dayKey: key),
    );
  }
}

class _ProvenanceTile extends StatelessWidget {
  const _ProvenanceTile({
    required this.label,
    required this.calories,
    required this.count,
    required this.icon,
  });

  final String label;
  final int calories;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppDimensions.sm),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: colors.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(label, style: text.labelMedium),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            count == 0 ? '—' : '$calories kcal',
            style: text.titleMedium,
          ),
          Text(
            '$count ${count == 1 ? 'entry' : 'entries'}',
            style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _AddMealSheet extends ConsumerStatefulWidget {
  const _AddMealSheet({required this.dayKey});
  final String dayKey;

  @override
  ConsumerState<_AddMealSheet> createState() => _AddMealSheetState();
}

class _AddMealSheetState extends ConsumerState<_AddMealSheet> {
  final _nameCtrl = TextEditingController();
  final _calCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  MealType _type = MealType.lunch;
  DataProvenance _provenance = DataProvenance.estimated;
  bool _saveTemplate = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _calCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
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
            Text('Log meal', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Meal name'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _calCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Calories (kcal)'),
            ),
            const SizedBox(height: AppDimensions.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _proteinCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Protein (g)'),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: TextField(
                    controller: _carbsCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Carbs (g)'),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: TextField(
                    controller: _fatCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Fat (g)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.md),
            Wrap(
              spacing: AppDimensions.sm,
              children: [
                for (final type in MealType.values)
                  ChoiceChip(
                    label: Text(type.label),
                    selected: type == _type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),
            SegmentedButton<DataProvenance>(
              segments: [
                for (final p in DataProvenance.values)
                  ButtonSegment(value: p, label: Text(p.label)),
              ],
              selected: {_provenance},
              onSelectionChanged: (set) =>
                  setState(() => _provenance = set.first),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _saveTemplate,
              onChanged: (v) => setState(() => _saveTemplate = v ?? false),
              title: const Text('Save to quick meals'),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppDimensions.xs),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: AppDimensions.sm),
            FilledButton(
              onPressed: _submit,
              child: const Text('Save meal'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final cal = int.tryParse(_calCtrl.text.trim());
    if (name.isEmpty) {
      setState(() => _error = 'Enter a meal name.');
      return;
    }
    if (cal == null || cal < 0 || cal > 10000) {
      setState(() => _error = 'Enter calories between 0 and 10,000.');
      return;
    }
    setState(() => _error = null);
    final pro = double.tryParse(_proteinCtrl.text.trim());
    final carb = double.tryParse(_carbsCtrl.text.trim());
    final fat = double.tryParse(_fatCtrl.text.trim());
    try {
      await updateWellness(ref, (repo) async {
        await repo.saveMeal(
          MealEntry(
            id: const Uuid().v4(),
            dayKey: widget.dayKey,
            type: _type,
            name: name,
            calories: cal,
            proteinG: pro,
            carbsG: carb,
            fatG: fat,
            provenance: _provenance,
            recordedAt: DateTime.now(),
          ),
        );
        if (_saveTemplate) {
          await repo.saveMealTemplate(
            SavedMeal(
              id: const Uuid().v4(),
              name: name,
              calories: cal,
              proteinG: pro,
              carbsG: carb,
              fatG: fat,
              provenance: _provenance,
            ),
          );
        }
      });
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save meal.');
    }
  }
}
