import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../sync/providers/sync_provider.dart';
import '../../providers/settings_provider.dart';
import '../widgets/appearance_selector.dart';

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

  Future<void> _deleteAllData(
    BuildContext context, {
    required String? uid,
    required bool retry,
  }) async {
    final scope = uid == null
        ? 'this device'
        : 'this device and your Mindspace Cloud backup';
    final otherDevices = uid == null
        ? ' Signing in later can restore previously synced entries.'
        : ' Other devices may still have copies that can sync back. A connection is required.';
    final confirmed = await ConfirmDialog.show(
      context,
      title: retry
          ? 'Retry wellness data deletion?'
          : 'Delete all personal data?',
      message:
          'This permanently erases mood check-ins, journals, thoughts and reframes, sleep logs, habits, and habit completions from $scope.'
          ' Your account, name, and preferences stay in place.$otherDevices'
          '${retry ? ' This also includes entries added since the first attempt.' : ''}',
      confirmLabel: 'Continue',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EraseConfirmation(uid: uid),
    );
    if (result != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result)));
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
    final deletion = ref.watch(personalDataDeletionProvider);
    final canErase =
        auth?.isLoading != true &&
        auth?.hasError != true &&
        deletion.canRetryFor(user?.uid);
    final lastSynced = sync.lastSyncedAt;
    final String accountStatus;
    if (auth?.isLoading == true && user == null) {
      accountStatus = 'Checking account…';
    } else if (auth?.hasError == true && user == null) {
      accountStatus = 'Account status is unavailable';
    } else if (deletion.blocksSync) {
      accountStatus = 'Cloud sync paused while deletion is pending';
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
      appBar: MindspaceAppBar(
        title: 'Profile & Settings',
        actions: [
          if (!context.canPop())
            IconButton(
              tooltip: 'Today',
              icon: const Icon(Icons.today_outlined),
              onPressed: () => context.go('/'),
            ),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: AppDimensions.pagePadding,
          children: [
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
                          onPressed: deletion.blocksSync
                              ? null
                              : () => ref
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
                        const SizedBox(height: AppDimensions.sm),
                        AppearanceSelector(
                          selected: settings.themeMode,
                          onChanged: (mode) => ref
                              .read(settingsProvider.notifier)
                              .setThemeMode(mode),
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
                  ListTile(
                    leading: Icon(Icons.tune_rounded, color: colors.primary),
                    title: const Text('Daily preferences'),
                    subtitle: const Text(
                      'Today sections and check-in questions',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/profile/daily'),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.import_export_rounded,
                      color: colors.primary,
                    ),
                    title: const Text('Backup & integrations'),
                    subtitle: const Text(
                      'Export JSON/CSV, restore, and privacy controls',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/profile/integrations'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xxl),
            const SectionHeader(title: 'Privacy & Data'),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                enabled: canErase && !deletion.isDeleting,
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: canErase ? colors.error : colors.textDisabled,
                ),
                title: Text(
                  deletion.pending == null
                      ? 'Delete All Personal Data'
                      : 'Retry Data Deletion',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: canErase ? colors.error : colors.textDisabled,
                  ),
                ),
                subtitle: Text(
                  deletion.pending != null && !deletion.canRetryFor(user?.uid)
                      ? 'Return to the account that started this request to finish deletion.'
                      : user == null
                      ? 'Erase wellness entries on this device'
                      : 'Erase wellness entries on this device and in your cloud backup',
                ),
                onTap: canErase && !deletion.isDeleting
                    ? () => _deleteAllData(
                        context,
                        uid: user?.uid,
                        retry: deletion.pending != null,
                      )
                    : null,
              ),
            ),
            if (deletion.pending != null || deletion.error != null) ...[
              const SizedBox(height: AppDimensions.sm),
              Semantics(
                liveRegion: true,
                child: Text(
                  deletion.error ?? 'Deletion is pending. Cloud sync stays paused until it finishes.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: deletion.error == null
                        ? colors.textSecondary
                        : colors.error,
                  ),
                ),
              ),
            ],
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

class _EraseConfirmation extends ConsumerWidget {
  const _EraseConfirmation({required this.uid});

  final String? uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.mindspaceColors;
    final deleting = ref.watch(
      personalDataDeletionProvider.select((state) => state.isDeleting),
    );
    return PopScope(
      canPop: !deleting,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          deleting
              ? 'Deleting wellness data…'
              : 'Permanently erase wellness data?',
        ),
        content: deleting
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      uid == null ? 'Erasing entries on this device.' : 'Confirming cloud deletion before clearing this device.',
                    ),
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  const LinearProgressIndicator(
                    semanticsLabel: 'Deletion in progress',
                  ),
                ],
              )
            : const Text(
                'This cannot be undone. You can cancel and keep your entries.',
              ),
        actions: [
          TextButton(
            onPressed: deleting ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: deleting
                ? null
                : () async {
                    final message = await ref
                        .read(personalDataDeletionProvider.notifier)
                        .erase(confirmedUid: uid);
                    if (context.mounted) Navigator.of(context).pop(message);
                  },
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
  }
}
