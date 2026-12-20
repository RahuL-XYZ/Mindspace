import 'package:flutter/material.dart';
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

class BodyMeasurementsScreen extends ConsumerWidget {
  const BodyMeasurementsScreen({super.key, this.day});

  final DateTime? day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final date = AppDateUtils.dateOnly(day ?? DateTime.now());
    final key = AppDateUtils.dayKey(date);
    final items = ref.watch(bodyMeasurementsProvider);
    final latest = items.isEmpty ? null : items.first;

    return Scaffold(
      appBar: const MindspaceAppBar(title: 'Body measurements'),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => _AddMeasurementSheet(dayKey: key),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log'),
      ),
      body: ListView(
        padding: AppDimensions.pagePadding.copyWith(bottom: 96),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Latest snapshot',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppDimensions.sm),
                Wrap(
                  spacing: AppDimensions.lg,
                  runSpacing: AppDimensions.sm,
                  children: [
                    _MetricReadout(
                      label: 'Weight',
                      value: latest?.weightKg == null
                          ? 'Not logged'
                          : '${latest!.weightKg!.toStringAsFixed(1)} kg',
                    ),
                    _MetricReadout(
                      label: 'Body fat',
                      value: latest?.bodyFatPct == null
                          ? 'Not logged'
                          : '${latest!.bodyFatPct!.toStringAsFixed(1)}%',
                    ),
                    _MetricReadout(
                      label: 'Waist',
                      value: latest?.waistCm == null
                          ? 'Not logged'
                          : '${latest!.waistCm!.toStringAsFixed(1)} cm',
                    ),
                    _MetricReadout(
                      label: 'Chest',
                      value: latest?.chestCm == null
                          ? 'Not logged'
                          : '${latest!.chestCm!.toStringAsFixed(1)} cm',
                    ),
                    _MetricReadout(
                      label: 'Hips',
                      value: latest?.hipsCm == null
                          ? 'Not logged'
                          : '${latest!.hipsCm!.toStringAsFixed(1)} cm',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          const SectionHeader(title: 'History'),
          if (items.isEmpty)
            const EmptyState(
              icon: Icons.straighten_outlined,
              title: 'No measurements logged',
              subtitle:
                  'Unrecorded metrics are shown as not logged instead of zero.',
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    ListTile(
                      leading: const Icon(Icons.straighten_outlined),
                      title: Text(items[i].dayKey),
                      subtitle: Text(_summary(items[i])),
                      trailing: IconButton(
                        tooltip: 'Delete measurement',
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => updateWellness(
                          ref,
                          (repo) => repo.deleteMeasurement(items[i].id),
                        ),
                      ),
                    ),
                    if (i < items.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _summary(BodyMeasurement m) {
    final parts = <String>[];
    if (m.weightKg != null) parts.add('${m.weightKg!.toStringAsFixed(1)} kg');
    if (m.bodyFatPct != null) parts.add('${m.bodyFatPct!.toStringAsFixed(1)}% fat');
    if (m.waistCm != null) parts.add('Waist ${m.waistCm!.toStringAsFixed(1)} cm');
    if (m.chestCm != null) parts.add('Chest ${m.chestCm!.toStringAsFixed(1)} cm');
    if (m.hipsCm != null) parts.add('Hips ${m.hipsCm!.toStringAsFixed(1)} cm');
    return parts.join(' · ');
  }
}

class _MetricReadout extends StatelessWidget {
  const _MetricReadout({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: text.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(value, style: text.titleSmall),
      ],
    );
  }
}

class _AddMeasurementSheet extends ConsumerStatefulWidget {
  const _AddMeasurementSheet({required this.dayKey});
  final String dayKey;

  @override
  ConsumerState<_AddMeasurementSheet> createState() =>
      _AddMeasurementSheetState();
}

class _AddMeasurementSheetState extends ConsumerState<_AddMeasurementSheet> {
  final _weightCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _waistCtrl = TextEditingController();
  final _chestCtrl = TextEditingController();
  final _hipsCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _weightCtrl.dispose();
    _fatCtrl.dispose();
    _waistCtrl.dispose();
    _chestCtrl.dispose();
    _hipsCtrl.dispose();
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
              'Log measurements',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppDimensions.md),
            TextField(
              controller: _weightCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Weight (kg)'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _fatCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Body fat (%)'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _waistCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Waist (cm)'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _chestCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Chest (cm)'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _hipsCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Hips (cm)'),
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
              child: const Text('Save measurements'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final measurement = BodyMeasurement(
      id: const Uuid().v4(),
      dayKey: widget.dayKey,
      weightKg: double.tryParse(_weightCtrl.text.trim()),
      bodyFatPct: double.tryParse(_fatCtrl.text.trim()),
      waistCm: double.tryParse(_waistCtrl.text.trim()),
      chestCm: double.tryParse(_chestCtrl.text.trim()),
      hipsCm: double.tryParse(_hipsCtrl.text.trim()),
      recordedAt: DateTime.now(),
    );
    if (!measurement.hasAnyMetric) {
      setState(() => _error = 'Enter at least one measurement.');
      return;
    }
    setState(() => _error = null);
    try {
      await updateWellness(ref, (repo) => repo.saveMeasurement(measurement));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save measurements.');
    }
  }
}
