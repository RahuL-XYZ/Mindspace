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
                'All reminders are optional and turned off by default. Enable only the ones that feel helpful.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              ...reminders.map(
                (r) => AppCard(
                  margin: const EdgeInsets.only(bottom: AppDimensions.md),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.sm,
                    vertical: AppDimensions.xs,
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Text(r.title, style: theme.textTheme.titleSmall),
                        subtitle: Text(
                          r.subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                        value: r.enabled,
                        onChanged: (val) => ref
                            .read(notificationSettingsProvider.notifier)
                            .setEnabled(r.id, val),
                      ),
                      if (r.enabled)
                        ListTile(
                          leading: const Icon(Icons.schedule_rounded, size: 20),
                          title: const Text('Reminder time'),
                          trailing: Text(
                            r.timeOfDay.format(context),
                            style: theme.textTheme.labelLarge,
                          ),
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: r.timeOfDay,
                            );
                            if (picked != null && context.mounted) {
                              await ref
                                  .read(notificationSettingsProvider.notifier)
                                  .setTime(r.id, picked);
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
