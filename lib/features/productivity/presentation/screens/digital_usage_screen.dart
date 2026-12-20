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
import '../../data/productivity_models.dart';
import '../../providers/productivity_provider.dart';

class DigitalUsageScreen extends ConsumerWidget {
  const DigitalUsageScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = AppDateUtils.dateOnly(day ?? DateTime.now());
    final key = AppDateUtils.dayKey(date);
    final entries = ref.watch(usageForDayProvider(key));
    final totalMin = entries.fold<int>(0, (sum, e) => sum + e.minutes);
    final byCategory = <UsageCategory, int>{};
    for (final e in entries) {
      byCategory.update(e.category, (v) => v + e.minutes, ifAbsent: () => e.minutes);
    }

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Digital usage'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _AddUsageSheet(dayKey: key),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log usage'),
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
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  entries.isEmpty ? 'Not logged' : '$totalMin min logged',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                if (byCategory.isNotEmpty) ...[
                  const SizedBox(height: AppDimensions.sm),
                  Wrap(
                    spacing: AppDimensions.sm,
                    runSpacing: AppDimensions.xs,
                    children: [
                      for (final e in byCategory.entries)
                        Chip(label: Text('${e.key.label}: ${e.value}m')),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'Entries'),
          if (entries.isEmpty)
            const EmptyState(
              icon: Icons.devices_outlined,
              title: 'No usage logged',
              subtitle:
                  'Manually track screen time by app or category. Native usage sync arrives in Phase 6.',
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    ListTile(
                      leading: const Icon(Icons.timer_outlined),
                      title: Text(entries[i].label),
                      subtitle: Text(entries[i].category.label),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${entries[i].minutes} min'),
                          IconButton(
                            tooltip: 'Delete entry',
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => updateProductivity(
                              ref,
                              (repo) => repo.deleteUsage(entries[i].id),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < entries.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AddUsageSheet extends ConsumerStatefulWidget {
  const _AddUsageSheet({required this.dayKey});
  final String dayKey;

  @override
  ConsumerState<_AddUsageSheet> createState() => _AddUsageSheetState();
}

class _AddUsageSheetState extends ConsumerState<_AddUsageSheet> {
  final _labelCtrl = TextEditingController();
  final _minCtrl = TextEditingController(text: '30');
  UsageCategory _category = UsageCategory.social;
  String? _error;

  @override
  void dispose() {
    _labelCtrl.dispose();
    _minCtrl.dispose();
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
            Text('Log usage', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _labelCtrl,
              decoration: const InputDecoration(
                labelText: 'App or activity',
                hintText: 'e.g. YouTube, Instagram',
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _minCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Minutes'),
            ),
            const SizedBox(height: AppDimensions.md),
            Wrap(
              spacing: AppDimensions.sm,
              runSpacing: AppDimensions.xs,
              children: [
                for (final c in UsageCategory.values)
                  ChoiceChip(
                    label: Text(c.label),
                    selected: c == _category,
                    onSelected: (_) => setState(() => _category = c),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: AppDimensions.xs),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: AppDimensions.md),
            FilledButton(
              onPressed: _submit,
              child: const Text('Save usage'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final label = _labelCtrl.text.trim();
    final min = int.tryParse(_minCtrl.text.trim());
    if (label.isEmpty) {
      setState(() => _error = 'Enter an app or activity name.');
      return;
    }
    if (min == null || min < 1 || min > 1440) {
      setState(() => _error = 'Enter minutes between 1 and 1,440.');
      return;
    }
    setState(() => _error = null);
    try {
      await updateProductivity(
        ref,
        (repo) => repo.saveUsage(
          DigitalUsageEntry(
            id: const Uuid().v4(),
            dayKey: widget.dayKey,
            category: _category,
            label: label,
            minutes: min,
            recordedAt: DateTime.now(),
          ),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save usage entry.');
    }
  }
}
