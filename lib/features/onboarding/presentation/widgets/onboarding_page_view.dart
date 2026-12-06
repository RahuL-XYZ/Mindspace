import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../data/onboarding_pages.dart';
import 'onboarding_illustration.dart';

/// Single slide inside the onboarding [PageView] with animated entrance.
class OnboardingPageView extends StatelessWidget {
  const OnboardingPageView({
    super.key,
    required this.page,
    required this.isActive,
    this.nameController,
  });

  final OnboardingPageData page;
  final bool isActive;
  final TextEditingController? nameController;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final textTheme = Theme.of(context).textTheme;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final accent = page.accentColorBuilder(colors);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        children: [
          if (!keyboardOpen)
            Expanded(
              flex: 4,
              child: Center(
                child: AnimatedOpacity(
                  opacity: isActive ? 1.0 : 0.4,
                  duration: AppDimensions.transition(context),
                  curve: Curves.easeOut,
                  child: AnimatedSlide(
                    offset: isActive ? Offset.zero : const Offset(0, 0.04),
                    duration: AppDimensions.transition(context),
                    curve: Curves.easeOutCubic,
                    child: OnboardingIllustration(
                      type: page.illustrationType,
                      accentColor: accent,
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            flex: 4,
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    page.title,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineLarge?.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    page.subtitle,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyLarge?.copyWith(
                      color: colors.textSecondary,
                      height: 1.55,
                    ),
                  ),
                  if (nameController != null) ...[
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      controller: nameController!,
                      hint: 'What should we call you? (optional)',
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                      textInputAction: TextInputAction.done,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
