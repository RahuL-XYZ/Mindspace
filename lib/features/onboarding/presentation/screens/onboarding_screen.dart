import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decorations.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../profile/providers/settings_provider.dart';
import '../../data/onboarding_pages.dart';
import '../widgets/onboarding_page_view.dart';

/// One-time welcome onboarding screen with swipe navigation and skip option.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();
  int _currentPage = 0;
  bool _finishing = false;

  bool get _isLastPage => _currentPage == onboardingPages.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _finishOnboarding() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final enteredName = _nameController.text.trim();
    if (enteredName.isNotEmpty) {
      await ref.read(settingsProvider.notifier).setUserName(enteredName);
    }
    await ref.read(settingsProvider.notifier).completeOnboarding();
    if (mounted) {
      context.go('/');
    }
  }

  void _nextPage() {
    if (_isLastPage) {
      _finishOnboarding();
    } else {
      _pageController.nextPage(
        duration: AppDimensions.transition(context),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.mindspaceColors;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final activeAccent = onboardingPages[_currentPage].accentColorBuilder(
      colors,
    );

    return Scaffold(
      body: Container(
        decoration: AppDecorations.screenBackdrop(colors),
        child: SafeArea(
          child: Column(
            children: [
              // Top Skip bar
              if (!_isLastPage && !keyboardOpen)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AnimatedOpacity(
                        opacity: _isLastPage ? 0.0 : 1.0,
                        duration: AppDimensions.transition(context),
                        child: IgnorePointer(
                          ignoring: _isLastPage,
                          child: TextButton(
                            onPressed: _finishOnboarding,
                            child: Text(
                              'Skip',
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: colors.textSecondary),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Swipeable pages
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: onboardingPages.length,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    final isLast = index == onboardingPages.length - 1;
                    return OnboardingPageView(
                      page: onboardingPages[index],
                      isActive: index == _currentPage,
                      nameController: isLast ? _nameController : null,
                    );
                  },
                ),
              ),

              // Dot indicator + primary action button
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        onboardingPages.length,
                        (index) => _PageDot(
                          isActive: index == _currentPage,
                          activeColor: activeAccent,
                          inactiveColor: colors.border,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AnimatedSwitcher(
                      duration: AppDimensions.transition(context),
                      child: AppButton(
                        key: ValueKey(_isLastPage),
                        label: _isLastPage ? 'Get Started' : 'Next',
                        icon: _isLastPage
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        backgroundColor: colors.inkButton,
                        isLoading: _finishing,
                        loadingLabel: 'Setting up...',
                        onPressed: _nextPage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageDot extends StatelessWidget {
  const _PageDot({
    required this.isActive,
    required this.activeColor,
    required this.inactiveColor,
  });

  final bool isActive;
  final Color activeColor;
  final Color inactiveColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDimensions.transition(context),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: isActive ? 28 : 8,
      height: 8,
      decoration: BoxDecoration(
        color: isActive ? activeColor : inactiveColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusCommon),
      ),
    );
  }
}
