import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Visual archetype rendered on each onboarding slide.
enum OnboardingIllustrationType {
  breathingOrb,
  growthSprout,
  moodConstellation,
}

/// Immutable configuration for a single onboarding page.
@immutable
class OnboardingPageData {
  const OnboardingPageData({
    required this.title,
    required this.subtitle,
    required this.illustrationType,
    required this.accentColorBuilder,
  });

  final String title;
  final String subtitle;
  final OnboardingIllustrationType illustrationType;
  final Color Function(MindspaceColors colors) accentColorBuilder;
}

/// Static list of onboarding pages shown once to first-time users.
final List<OnboardingPageData> onboardingPages = [
  OnboardingPageData(
    title: 'Find Your Calm',
    subtitle:
        'Track your mood, journal your thoughts, and breathe through each moment.',
    illustrationType: OnboardingIllustrationType.breathingOrb,
    accentColorBuilder: (colors) => colors.primary,
  ),
  OnboardingPageData(
    title: 'Reflect & Grow',
    subtitle:
        'Build daily habits, capture your insights, and discover patterns in your journey.',
    illustrationType: OnboardingIllustrationType.growthSprout,
    accentColorBuilder: (colors) => colors.secondary,
  ),
  OnboardingPageData(
    title: 'Your Space, Your Pace',
    subtitle:
        'No pressure. No notifications you don\'t want. Just a gentle companion for your mind.',
    illustrationType: OnboardingIllustrationType.moodConstellation,
    accentColorBuilder: (colors) => colors.accentBlue,
  ),
];
