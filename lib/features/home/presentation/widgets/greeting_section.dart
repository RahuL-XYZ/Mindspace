import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';

class GreetingSection extends StatelessWidget {
  const GreetingSection({
    super.key,
    required this.userName,
    required this.now,
    required this.date,
    required this.onDateOptions,
  });

  final String userName;
  final DateTime now;
  final DateTime date;
  final VoidCallback onDateOptions;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    final name = userName.trim();
    final isToday = AppDateUtils.isSameDay(now, date);
    final greeting = AppDateUtils.greetingForHour(now.hour);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: colors.textSecondary,
                    padding: const EdgeInsetsDirectional.only(
                      end: AppDimensions.sm,
                    ),
                  ),
                  onPressed: onDateOptions,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: AppDimensions.iconSm,
                        semanticLabel: 'Date options',
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Flexible(
                        child: Text(
                          AppDateUtils.formatFullDate(date),
                          style: text.labelMedium,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.xs),
                      const Icon(
                        Icons.keyboard_arrow_down,
                        size: AppDimensions.iconSm,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            IconButton.filledTonal(
              tooltip: 'Open profile',
              onPressed: () => context.push('/profile'),
              style: IconButton.styleFrom(
                minimumSize: const Size.square(AppDimensions.minTouchTarget),
                foregroundColor: colors.primary,
                backgroundColor: colors.primarySoft,
              ),
              icon: name.isEmpty
                  ? const Icon(Icons.person_outline)
                  : Text(
                      name.characters.first.toUpperCase(),
                      style: text.titleMedium?.copyWith(color: colors.primary),
                    ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.lg),
        Semantics(
          header: true,
          child: Text(
            isToday
                ? (name.isEmpty ? greeting : '$greeting, $name')
                : 'Day overview',
            style: text.displayLarge,
          ),
        ),
        const SizedBox(height: AppDimensions.xs),
        if (isToday)
          Text('Make a little room for yourself today.', style: text.bodySmall),
      ],
    );
  }
}
