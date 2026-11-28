import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/database/hive_database.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../habits/providers/habits_provider.dart';
import '../../../habits/providers/sleep_provider.dart';
import '../../../journal/providers/journal_provider.dart';
import '../../../mood/providers/mood_provider.dart';
import '../../../sync/providers/sync_provider.dart';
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
    final isSignedIn = ref.read(firestoreSyncServiceProvider).isSignedIn;
    final first = await ConfirmDialog.show(
      context,
      title: 'Delete all personal data?',
      message: isSignedIn
          ? 'This will permanently erase all mood check-ins, thought entries, daily journals, habits, and sleep logs from this device and Mindspace Cloud.'
          : 'This will permanently erase all mood check-ins, thought entries, and daily journals stored on this device.',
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
    if (isSignedIn) {
      try {
        await ref.read(firestoreSyncServiceProvider).clearAllRemoteData();
      } catch (_) {
        // Local data is cleared; ignore transient network errors on cloud cleanup.
      }
    }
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
    final syncState = ref.watch(syncControllerProvider);
    final firebaseReady = Firebase.apps.isNotEmpty;
    final authUser = firebaseReady
        ? ref.watch(authStateProvider).valueOrNull
        : null;
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final hasName = settings.hasUserName;
    final trimmedName = settings.userName.trim();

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
              onTap: () => _editName(context, ref, settings.userName),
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
                      child: hasName
                          ? Text(
                              trimmedName[0].toUpperCase(),
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : Icon(
                              Icons.person_outline_rounded,
                              size: 26,
                              color: colors.textPrimary,
                            ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasName ? trimmedName : 'Set your name',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: hasName
                                ? colors.textPrimary
                                : colors.textSecondary,
                          ),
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
            Text('Account & Cloud Sync', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppDimensions.sm),
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: authUser == null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colors.secondarySoft,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusCommon,
                                ),
                              ),
                              child: Icon(
                                Icons.cloud_off_outlined,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Not signed in',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  Text(
                                    'Sign in to back up and sync your data online',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.md),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => context.push('/auth'),
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: const Text('Sign In / Create Account'),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colors.secondarySoft,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusCommon,
                                ),
                              ),
                              child: Icon(
                                Icons.cloud_done_outlined,
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    authUser.email ?? 'Signed in',
                                    style: theme.textTheme.titleSmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    syncState.isSyncing
                                        ? 'Syncing with Firestore...'
                                        : syncState.lastSyncedAt != null
                                            ? 'Last synced ${AppDateUtils.formatDateTime(syncState.lastSyncedAt!)}'
                                            : 'Connected to Mindspace Cloud',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (syncState.error != null) ...[
                          const SizedBox(height: AppDimensions.sm),
                          Text(
                            syncState.error!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppDimensions.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                label: 'Sync Now',
                                icon: Icons.sync_rounded,
                                isLoading: syncState.isSyncing,
                                loadingLabel: 'Syncing...',
                                onPressed: () => ref
                                    .read(syncControllerProvider.notifier)
                                    .syncNow(),
                              ),
                            ),
                            const SizedBox(width: AppDimensions.sm),
                            OutlinedButton(
                              onPressed: () async {
                                final ok = await ConfirmDialog.show(
                                  context,
                                  title: 'Sign out?',
                                  message:
                                      'Your local data stays on this device, and cloud sync will pause until you sign back in.',
                                  confirmLabel: 'Sign Out',
                                );
                                if (ok) {
                                  await ref
                                      .read(authControllerProvider.notifier)
                                      .signOut();
                                }
                              },
                              child: const Text('Sign Out'),
                            ),
                          ],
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
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusCommon,
                      ),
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
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusCommon,
                      ),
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
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppDimensions.radiusCommon,
                        ),
                        child: Image.asset(
                          'assets/images/app_logo_icon.png',
                          width: 48,
                          height: 48,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.appName,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppStrings.tagline,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
