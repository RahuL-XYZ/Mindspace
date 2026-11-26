import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_button.dart';

/// Reference-styled top greeting bar + expressive "Balance Your Mind and Life" headline.
class GreetingSection extends StatelessWidget {
  const GreetingSection({
    super.key,
    required this.userName,
  });

  final String userName;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final trimmedName = userName.trim();
    final hasName = trimmedName.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: () => context.go('/profile'),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.primarySoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.border, width: 1.5),
                ),
                child: Center(
                  child: hasName
                      ? Text(
                          trimmedName[0].toUpperCase(),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        )
                      : Icon(
                          Icons.person_outline_rounded,
                          size: 22,
                          color: colors.textPrimary,
                        ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppDateUtils.greetingForHour(now.hour),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  Text(
                    hasName ? '$trimmedName ☀️' : 'Welcome ☀️',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            AppCircleIconButton(
              icon: Icons.notifications_none_rounded,
              showBadgeDot: true,
              tooltip: 'Reminders',
              onTap: () => context.push('/profile/notifications'),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.xl),
        RichText(
          text: TextSpan(
            style: theme.textTheme.displaySmall?.copyWith(
              color: colors.textPrimary,
            ),
            children: const [
              TextSpan(text: 'Balance Your '),
              TextSpan(
                text: 'Mind',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              TextSpan(text: '\nand '),
              TextSpan(
                text: 'Life',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
