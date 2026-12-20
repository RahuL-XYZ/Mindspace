import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/utils/date_utils.dart';
import '../../data/life_day.dart';
import '../../providers/life_day_provider.dart';

Future<bool> saveTrackingChange(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
    return false;
  }
}

Future<String?> askTrackingValue(
  BuildContext context, {
  required String label,
  required String? Function(String value) validate,
  String initial = '',
  TextInputType keyboard = TextInputType.text,
  bool clear = false,
}) => showDialog<String>(
  context: context,
  builder: (context) => _ValueDialog(
    label: label,
    validate: validate,
    initial: initial,
    keyboard: keyboard,
    clear: clear,
  ),
);

class _ValueDialog extends StatefulWidget {
  const _ValueDialog({
    required this.label,
    required this.validate,
    required this.initial,
    required this.keyboard,
    required this.clear,
  });

  final String label;
  final String? Function(String) validate;
  final String initial;
  final TextInputType keyboard;
  final bool clear;

  @override
  State<_ValueDialog> createState() => _ValueDialogState();
}

class _ValueDialogState extends State<_ValueDialog> {
  final _form = GlobalKey<FormState>();
  late String _value = widget.initial;

  void _submit() {
    if (_form.currentState!.validate()) Navigator.pop(context, _value.trim());
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.label),
    scrollable: true,
    content: Form(
      key: _form,
      child: TextFormField(
        autofocus: true,
        initialValue: widget.initial,
        keyboardType: widget.keyboard,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: widget.label),
        onChanged: (value) => _value = value,
        onFieldSubmitted: (_) => _submit(),
        validator: (value) => widget.validate(value?.trim() ?? ''),
      ),
    ),
    actions: [
      if (widget.clear)
        TextButton(
          onPressed: () => Navigator.pop(context, ''),
          child: const Text('Clear'),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Save')),
    ],
  );
}

Future<void> logDayMetric(
  BuildContext context,
  WidgetRef ref,
  String key,
  DayMetric metric,
) async {
  final value = ref.read(lifeDayProvider(key)).metrics[metric];
  final input = await askTrackingValue(
    context,
    label: '${metric.label} (${metric.unit})',
    initial: value?.toString() ?? '',
    keyboard: TextInputType.number,
    clear: value != null,
    validate: (text) {
      final amount = int.tryParse(text);
      return amount == null || amount < 0 || amount > metric.maximum
          ? 'Enter a whole number from 0 to ${metric.maximum}.'
          : null;
    },
  );
  if (input == null || !context.mounted) return;
  await saveTrackingChange(
    context,
    () => editLifeDay(ref, key, (day) {
      final metrics = {...day.metrics};
      if (input.isEmpty) {
        metrics.remove(metric);
      } else {
        metrics[metric] = int.parse(input);
      }
      return day.copyWith(metrics: metrics);
    }),
  );
}

Future<void> logWater(
  BuildContext context,
  WidgetRef ref,
  String key, {
  WaterEntry? existing,
}) async {
  final input = await askTrackingValue(
    context,
    label: 'Water (mL)',
    initial: existing?.millilitres.toString() ?? '',
    keyboard: TextInputType.number,
    clear: existing != null,
    validate: (text) {
      final ml = int.tryParse(text);
      return ml == null || ml < 1 || ml > 10000
          ? 'Enter 1 to 10,000 mL.'
          : null;
    },
  );
  if (input == null || !context.mounted) return;
  if (input.isEmpty) {
    await saveTrackingChange(
      context,
      () => editLifeDay(
        ref,
        key,
        (day) => day.copyWith(
          water: day.water.where((entry) => entry.id != existing!.id).toList(),
        ),
      ),
    );
    return;
  }
  await addWater(context, ref, key, int.parse(input), existing: existing);
}

Future<bool> addWater(
  BuildContext context,
  WidgetRef ref,
  String key,
  int ml, {
  WaterEntry? existing,
}) {
  final record = WaterEntry(
    existing?.id ?? const Uuid().v4(),
    ml,
    existing?.recordedAt ??
        AppDateUtils.entryTime(AppDateUtils.parseDay(key)!).toUtc(),
  );
  return saveTrackingChange(
    context,
    () => editLifeDay(
      ref,
      key,
      (day) => day.copyWith(
        water: {
          for (final entry in day.water) entry.id: entry,
          record.id: record,
        }.values.toList(),
      ),
    ),
  );
}
