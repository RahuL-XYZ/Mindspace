import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/database/hive_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../habits/providers/habits_provider.dart';
import '../../../habits/providers/sleep_provider.dart';
import '../../../journal/providers/journal_provider.dart';
import '../../../mood/providers/mood_provider.dart';
import '../../../thought_journal/providers/thought_provider.dart';
import '../../providers/settings_provider.dart';

/// Profile & Settings screen with persistent Light / Dark / System theme switching.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    String currentName,
  ) async {
    final controller = TextEditingController(text: currentName);
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your Name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Enter your name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      await ref.read(settingsProvider.notifier).setUserName(controller.text);
    }
    controller.dispose();
  }

  Future<void> _deleteAllData(BuildContext context, WidgetRef ref) async {
    final first = await ConfirmDialog.show(
      context,
      title: 'Delete all personal data?',
      message:
          'This will permanently erase all mood check-ins, thought entries, and daily journals stored on this device.',
      confirmLabel: 'Continue',
      isDestructive: true,
    );
    if (!first || !context.mounted) return;

    final second = await ConfirmDialog.show(
      context,
      title: 'Are you completely sure?',
      message: 'This action cannot be undone.',
      confirmLabel: 'Delete Everything',
      isDestructive: true,
    );
    if (!second) return;

    await HiveDatabase.clearAllData();
    ref.read(moodListProvider.notifier).refresh();
    ref.read(thoughtListProvider.notifier).refresh();
    ref.read(journalListProvider.notifier).refresh();
    ref.read(habitListProvider.notifier).refresh();
    ref.read(habitCompletionsProvider.notifier).refresh();
    ref.read(sleepListProvider.notifier).refresh();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All local data has been deleted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final initial = settings.userName.trim().isNotEmpty
        ? settings.userName.trim()[0].toUpperCase()
        : 'M';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppDimensions.xl,
            AppDimensions.md,
            AppDimensions.xl,
            110,
          ),
          children: [
            Text(
              'Profile & Settings',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: colors.primarySoft,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.border, width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        initial,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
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
                          settings.userName,
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          'Local-first private space',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppCircleIconButton(
                    icon: Icons.edit_outlined,
                    size: 40,
                    iconSize: 18,
                    tooltip: 'Edit name',
                    onTap: () => _editName(context, ref, settings.userName),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
            Text('Appearance', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppDimensions.sm),
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.md),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('System'),
                      icon: Icon(Icons.brightness_auto_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Light'),
                      icon: Icon(Icons.light_mode_outlined, size: 18),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Dark'),
                      icon: Icon(Icons.dark_mode_outlined, size: 18),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (selected) {
                    ref
                        .read(settingsProvider.notifier)
                        .setThemeMode(selected.first);
                  },
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
            Text('Notifications', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppDimensions.sm),
            AppCard(
              onTap: () => context.push('/profile/notifications'),
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colors.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.notifications_none_rounded,
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Reminders', style: theme.textTheme.titleSmall),
                        Text(
                          'Optional check-in & journal reminders',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
            Text('Privacy & Data', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppDimensions.sm),
            AppCard(
              onTap: () => _deleteAllData(context, ref),
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.delete_forever_outlined,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delete All Personal Data',
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          'Erase all entries stored locally on this device',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
            Text('About Mindspace', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppDimensions.sm),
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.appName, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    AppStrings.tagline,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(
                    AppStrings.wellnessDisclaimer,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
