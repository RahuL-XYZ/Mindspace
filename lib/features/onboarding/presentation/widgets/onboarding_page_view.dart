import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../data/onboarding_pages.dart';
import 'onboarding_illustration.dart';

/// Single slide inside the onboarding [PageView] with animated entrance.
class OnboardingPageView extends StatelessWidget {
  const OnboardingPageView({
    super.key,
    required this.page,
    required this.isActive,
  });

  final OnboardingPageData page;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final textTheme = Theme.of(context).textTheme;
    final accent = page.accentColorBuilder(colors);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        children: [
          Expanded(
            flex: 5,
            child: Center(
              child: AnimatedOpacity(
                opacity: isActive ? 1.0 : 0.4,
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                child: AnimatedSlide(
                  offset: isActive ? Offset.zero : const Offset(0, 0.04),
                  duration: const Duration(milliseconds: 400),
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
            flex: 3,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.md),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
