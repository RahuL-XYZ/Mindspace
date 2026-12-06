import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/services/notification_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_app_bar.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_content.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../profile/providers/settings_provider.dart';
import '../../../sync/providers/sync_provider.dart';
import '../../providers/auth_provider.dart';

/// Mindspace Sign In & Create Account screen for cloud backup & sync.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = ref.read(authControllerProvider.notifier);

    bool ok;
    if (_isSignUp) {
      ok = await auth.signUpWithEmail(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (ok && _nameController.text.trim().isNotEmpty) {
        await ref
            .read(settingsProvider.notifier)
            .setUserName(_nameController.text.trim());
      }
    } else {
      ok = await auth.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );
      final user = ref.read(firebaseAuthProvider).currentUser;
      if (ok && user?.displayName != null && user!.displayName!.isNotEmpty) {
        await ref
            .read(settingsProvider.notifier)
            .setUserName(user.displayName!);
      }
    }

    if (ok && mounted) {
      // Save FCM token for this user and trigger initial two-way cloud sync.
      await ref.read(notificationServiceProvider).syncFcmTokenForCurrentUser();
      final synced = await ref.read(syncControllerProvider.notifier).syncNow();
      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              synced
                  ? (_isSignUp
                        ? 'Account created and synced.'
                        : 'Signed in and synced.')
                  : (_isSignUp
                        ? 'Account created. See Profile for sync status.'
                        : 'Signed in. See Profile for sync status.'),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your email above to receive a reset link.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final sent = await ref
        .read(authControllerProvider.notifier)
        .sendPasswordReset(email);
    if (sent && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Password reset email sent to $email'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final syncState = ref.watch(syncControllerProvider);
    final isBusy = authState.isLoading || syncState.isSyncing;
    final theme = Theme.of(context);
    final colors = context.mindspaceColors;

    return Container(
      decoration: AppDecorations.screenBackdrop(colors),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: MindspaceAppBar(
          title: _isSignUp ? 'Create Account' : 'Sign In',
        ),
        body: AppContent(
          child: ListView(
            padding: AppDimensions.pagePadding,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                  child: Image.asset(
                    'assets/images/app_logo_wordmark.png',
                    height: 74,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.lg),
              AppCard(
                variant: AppCardVariant.accent,
                padding: const EdgeInsets.all(AppDimensions.lg),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: 0.8),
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
                            'Online Backup & Sync',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Keep your moods, thoughts, journals, sleep, and habits safely synced across devices.',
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
              AppCard(
                padding: const EdgeInsets.all(AppDimensions.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_isSignUp) ...[
                        AppTextField(
                          controller: _nameController,
                          label: 'Your Name',
                          hint: 'Your name',
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              AppValidators.requiredField(v, label: 'Name'),
                        ),
                        const SizedBox(height: AppDimensions.lg),
                      ],
                      AppTextField(
                        controller: _emailController,
                        label: 'Email',
                        hint: 'you@example.com',
                        prefixIcon: const Icon(Icons.email_outlined),
                        textInputAction: TextInputAction.next,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Email is required';
                          }
                          if (!v.contains('@') || !v.contains('.')) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppDimensions.lg),
                      Text('Password', style: theme.textTheme.labelLarge),
                      const SizedBox(height: AppDimensions.sm),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Password is required';
                          }
                          if (v.length < 6) {
                            return 'Use at least 6 characters';
                          }
                          return null;
                        },
                        decoration: InputDecoration(
                          hintText: 'At least 6 characters',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      if (!_isSignUp)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: isBusy ? null : _forgotPassword,
                            child: const Text('Forgot password?'),
                          ),
                        ),
                      if (authState.errorMessage != null) ...[
                        const SizedBox(height: AppDimensions.sm),
                        Container(
                          padding: const EdgeInsets.all(AppDimensions.md),
                          decoration: BoxDecoration(
                            color: context.mindspaceColors.error.withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusSm,
                            ),
                          ),
                          child: Text(
                            authState.errorMessage!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: context.mindspaceColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppDimensions.xl),
                      AppButton(
                        label: _isSignUp ? 'Create Account' : 'Sign In',
                        isLoading: isBusy,
                        loadingLabel: syncState.isSyncing
                            ? 'Syncing...'
                            : 'Please wait...',
                        onPressed: _submit,
                      ),
                      const SizedBox(height: AppDimensions.md),
                      TextButton(
                        onPressed: isBusy
                            ? null
                            : () {
                                ref
                                    .read(authControllerProvider.notifier)
                                    .clearError();
                                setState(() => _isSignUp = !_isSignUp);
                              },
                        child: Text(
                          _isSignUp
                              ? 'Already have an account? Sign In'
                              : "Don't have an account? Create one",
                        ),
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
