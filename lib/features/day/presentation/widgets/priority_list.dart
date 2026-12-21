import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/utils/date_utils.dart';
import '../../data/life_day.dart';
import '../../providers/life_day_provider.dart';
import 'day_actions.dart';

class PriorityList extends ConsumerWidget {
  const PriorityList({
    super.key,
    required this.day,
    this.title = 'Top priorities',
    this.compact = false,
  });

  final String day;
  final String title;
  final bool compact;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    DailyPriority? item,
  ) async {
    final input = await askTrackingValue(
      context,
      label: item == null ? 'Add priority' : 'Edit priority',
      initial: item?.title ?? '',
      clear: item != null,
      validate: (value) => value.isEmpty || value.length > 120
          ? 'Enter a title up to 120 characters.'
          : null,
    );
    if (input == null || !context.mounted) return;
    final id = item?.id ?? const Uuid().v4();
    await saveTrackingChange(
      context,
      () => editLifeDay(ref, day, (record) {
        final priorities = [
          for (final priority in record.priorities)
            if (priority.id != id)
              priority
            else if (input.isNotEmpty)
              DailyPriority(id, input, completed: priority.completed),
          if (item == null && record.priorities.length < 3)
            DailyPriority(id, input),
        ];
        return record.copyWith(priorities: priorities);
      }),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(lifeDayProvider(day)).priorities;
    final future = AppDateUtils.parseDay(day)!
        .isAfter(AppDateUtils.dateOnly(DateTime.now()));
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: title,
          actionLabel: items.length < 3 ? 'Add priority' : null,
          onAction: items.length < 3 ? () => _edit(context, ref, null) : null,
        ),
        if (items.isEmpty)
          Text(
            'Choose up to three things to focus on.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        for (final item in compact ? items.take(3) : items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Checkbox(
              value: item.completed,
              onChanged: future
                  ? null
                  : (done) => saveTrackingChange(
                      context,
                      () => editLifeDay(
                        ref,
                        day,
                        (record) => record.copyWith(
                          priorities: [
                            for (final current in record.priorities)
                              if (current.id == item.id)
                                DailyPriority(
                                  current.id,
                                  current.title,
                                  completed: done!,
                                )
                              else
                                current,
                          ],
                        ),
                      ),
                    ),
            ),
            title: Text(item.title),
            trailing: IconButton(
              tooltip: 'Edit priority',
              onPressed: () => _edit(context, ref, item),
              icon: const Icon(Icons.edit_outlined),
            ),
          ),
      ],
    );
    return compact ? content : AppCard(child: content);
  }
}
