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
import '../../../../core/widgets/section_header.dart';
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
    var draft = currentName;
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Your name'),
        content: TextFormField(
          initialValue: currentName,
          onChanged: (value) => draft = value,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Name'),
          onFieldSubmitted: (value) => Navigator.of(ctx).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(draft),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved != null && context.mounted) {
      await ref.read(settingsProvider.notifier).setUserName(saved);
    }
  }

  Future<void> _deleteAllData(BuildContext context, WidgetRef ref) async {
    final isSignedIn = ref.read(firestoreSyncServiceProvider).isSignedIn;
    final first = await ConfirmDialog.show(
      context,
      title: 'Delete all personal data?',
      message: isSignedIn
          ? 'This will permanently erase all mood check-ins, thought entries, daily journals, habits, and sleep logs from this device and Mindspace Cloud.'
          : 'This will permanently erase all mood check-ins, thought entries, daily journals, habits, and sleep logs stored on this device.',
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
    if (!second || !context.mounted) return;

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
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;
    final name = settings.userName.trim();
    final auth = Firebase.apps.isEmpty ? null : ref.watch(authStateProvider);
    final user = auth?.valueOrNull;
    final sync = ref.watch(syncControllerProvider);
    final lastSynced = sync.lastSyncedAt;
    final String accountStatus;
    if (auth?.isLoading == true && user == null) {
      accountStatus = 'Checking account…';
    } else if (auth?.hasError == true && user == null) {
      accountStatus = 'Account status is unavailable';
    } else if (user == null) {
      accountStatus = 'Signed out · Entries are stored on this device';
    } else if (sync.isSyncing) {
      accountStatus = 'Syncing with Mindspace Cloud…';
    } else if (lastSynced != null) {
      accountStatus = 'Last synced ${AppDateUtils.formatDateTime(lastSynced)}';
    } else {
      accountStatus = 'Connected to Mindspace Cloud';
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppDimensions.pagePadding,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Profile & Settings',
                style: theme.textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: AppDimensions.lg),
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => _editName(context, ref, settings.userName),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: colors.primarySoft,
                foregroundColor: colors.primary,
                child: name.isEmpty
                    ? const Icon(Icons.person_outline_rounded)
                    : Text(
                        name.characters.first.toUpperCase(),
                        style: theme.textTheme.titleLarge,
                      ),
              ),
              title: Text(
                name.isEmpty ? 'Set your name' : name,
                style: theme.textTheme.titleLarge,
              ),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: 'Edit name',
                onPressed: () => _editName(context, ref, settings.userName),
              ),
            ),
            const SizedBox(height: AppDimensions.xxl),
            const SectionHeader(title: 'Account & Cloud Sync'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        user == null
                            ? Icons.cloud_off_outlined
                            : Icons.cloud_done_outlined,
                        color: colors.primary,
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (user != null)
                              Text(
                                user.email ?? 'Signed in',
                                style: theme.textTheme.titleSmall,
                              ),
                            Semantics(
                              liveRegion: sync.isSyncing,
                              child: Text(
                                accountStatus,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (user != null && sync.error != null) ...[
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      sync.error!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: AppDimensions.sm),
                  if (user == null)
                    FilledButton.icon(
                      onPressed: auth?.isLoading == true
                          ? null
                          : () => context.push('/auth'),
                      icon: const Icon(
                        Icons.login_rounded,
                        size: AppDimensions.iconSm,
                      ),
                      label: const Text('Sign In / Create Account'),
                    )
                  else
                    Wrap(
                      spacing: AppDimensions.sm,
                      runSpacing: AppDimensions.xs,
                      children: [
                        AppButton(
                          label: 'Sync Now',
                          icon: Icons.sync_rounded,
                          isLoading: sync.isSyncing,
                          loadingLabel: 'Syncing…',
                          isOutlined: true,
                          isFullWidth: false,
                          onPressed: () => ref
                              .read(syncControllerProvider.notifier)
                              .syncNow(),
                        ),
                        TextButton(
                          onPressed: () async {
                            final confirmed = await ConfirmDialog.show(
                              context,
                              title: 'Sign out?',
                              message: 'Your local data stays on this device, and cloud sync will pause until you sign back in.',
                              confirmLabel: 'Sign Out',
                            );
                            if (confirmed && context.mounted) {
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
            const SizedBox(height: AppDimensions.xxl),
            const SectionHeader(title: 'Preferences'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDimensions.lg,
                      AppDimensions.lg,
                      AppDimensions.lg,
                      AppDimensions.sm,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Appearance', style: theme.textTheme.titleMedium),
                        const SizedBox(height: AppDimensions.xs),
                        Wrap(
                          spacing: AppDimensions.sm,
                          children: [
                            for (final (mode, label) in const [
                              (ThemeMode.system, 'System'),
                              (ThemeMode.light, 'Light'),
                              (ThemeMode.dark, 'Dark'),
                            ])
                              ChoiceChip(
                                label: Text(label),
                                selected: settings.themeMode == mode,
                                onSelected: (_) => ref
                                    .read(settingsProvider.notifier)
                                    .setThemeMode(mode),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(
                    height: 1,
                    indent: AppDimensions.lg,
                    endIndent: AppDimensions.lg,
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.notifications_none_rounded,
                      color: colors.primary,
                    ),
                    title: const Text('Reminders'),
                    subtitle: const Text('Check-in and journal notifications'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/profile/notifications'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xxl),
            const SectionHeader(title: 'Privacy & Data'),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: colors.error,
                ),
                title: Text(
                  'Delete All Personal Data',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: colors.error,
                  ),
                ),
                subtitle: Text(
                  user == null
                      ? 'Erase the entries stored on this device'
                      : 'Erase your local and cloud entries',
                ),
                onTap: () => _deleteAllData(context, ref),
              ),
            ),
            const SizedBox(height: AppDimensions.xxl),
            const SectionHeader(title: 'About Mindspace'),
            Text(AppStrings.tagline, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppDimensions.sm),
            Text(
              AppStrings.wellnessDisclaimer,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
