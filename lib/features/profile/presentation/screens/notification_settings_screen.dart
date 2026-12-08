import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_content.dart';
import '../../providers/notification_settings_provider.dart';

/// Optional reminder settings screen (all reminders off by default).
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminders = ref.watch(notificationSettingsProvider);
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const MindspaceAppBar(title: 'Reminders'),
        body: AppContent(
          child: ListView(
            padding: const EdgeInsets.all(AppDimensions.xl),
            children: [
              Text(
                'Choose when Mindspace reminds you to check in.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              ...reminders.map(
                (reminder) => AppCard(
                  margin: const EdgeInsets.only(bottom: AppDimensions.md),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.sm,
                    vertical: AppDimensions.xs,
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(
                          reminder.title,
                          style: theme.textTheme.titleSmall,
                        ),
                        subtitle: Text(
                          reminder.subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        value: reminder.enabled,
                        onChanged: (enabled) => ref
                            .read(notificationSettingsProvider.notifier)
                            .setEnabled(reminder.id, enabled),
                      ),
                      if (reminder.enabled)
                        ListTile(
                          leading: const Icon(Icons.schedule_rounded, size: 20),
                          title: const Text('Reminder time'),
                          trailing: Text(
                            reminder.timeOfDay.format(context),
                            style: theme.textTheme.labelLarge,
                          ),
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: reminder.timeOfDay,
                            );
                            if (picked != null && context.mounted) {
                              await ref
                                  .read(notificationSettingsProvider.notifier)
                                  .setTime(reminder.id, picked);
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
