import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_button.dart';

class GreetingSection extends StatelessWidget {
  const GreetingSection({super.key, required this.userName});

  final String userName;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final text = Theme.of(context).textTheme;
    final colors = context.mindspaceColors;
    final name = userName.trim();
    final greeting = AppDateUtils.greetingForHour(now.hour);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppDateUtils.formatFullDate(now),
                style: text.bodySmall,
              ),
            ),
            AppCircleIconButton(
              icon: Icons.notifications_none_rounded,
              tooltip: 'Reminders',
              onTap: () => context.push('/profile/notifications'),
            ),
            const SizedBox(width: AppDimensions.sm),
            Tooltip(
              message: 'Open profile',
              child: Material(
                color: colors.primarySoft,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => context.go('/profile'),
                  child: SizedBox.square(
                    dimension: AppDimensions.minTouchTarget,
                    child: Center(
                      child: name.isEmpty
                          ? Icon(
                              Icons.person_outline_rounded,
                              color: colors.primary,
                            )
                          : Text(
                              name.characters.first.toUpperCase(),
                              style: text.titleMedium,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        Semantics(
          header: true,
          child: Text(
            name.isEmpty ? greeting : '$greeting, $name',
            style: text.headlineLarge,
          ),
        ),
      ],
    );
  }
}
