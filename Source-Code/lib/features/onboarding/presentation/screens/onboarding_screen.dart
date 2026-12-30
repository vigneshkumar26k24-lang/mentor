import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:mentorio/shared/widgets/app_button.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.badgeLabel,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final String badgeLabel;
}

/// Simple, senior-friendly onboarding flow explaining Mentorio's purpose with
/// clear **Get Started** and **Log In** navigation.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    required this.onboardingController,
    required this.onGetStarted,
    required this.onLogin,
    super.key,
  });

  final OnboardingController onboardingController;
  final VoidCallback onGetStarted;
  final VoidCallback onLogin;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      badgeLabel: 'Step 1 of 3',
      title: 'Connect With Trusted Mentors',
      description:
          'Discover experienced mentors who guide your skills, career goals, and learning journey one step at a time.',
      icon: Icons.groups_rounded,
      accentColor: AppColors.primary,
    ),
    _OnboardingSlide(
      badgeLabel: 'Step 2 of 3',
      title: 'Schedule & Track Every Session',
      description:
          'Book mentorship meetings easily, receive friendly reminders, and view your weekly progress in clear charts.',
      icon: Icons.calendar_month_rounded,
      accentColor: AppColors.secondary,
    ),
    _OnboardingSlide(
      badgeLabel: 'Step 3 of 3',
      title: 'Made Simple For Everyone',
      description:
          'Enjoy large buttons, readable fonts, clear icons, and adjustable text size on both Android phones and Web.',
      icon: Icons.accessibility_new_rounded,
      accentColor: AppColors.success,
    ),
  ];

  bool get _isLastPage => _currentPage == _slides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToPage(int index) {
    return _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _handleGetStarted() async {
    await widget.onboardingController.completeOnboarding();
    if (mounted) {
      widget.onGetStarted();
    }
  }

  Future<void> _handleLogin() async {
    await widget.onboardingController.completeOnboarding();
    if (mounted) {
      widget.onLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: EdgeInsets.all(
                isMobile ? AppSpacing.lg : AppSpacing.xxl,
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: AppRadius.smBorder,
                            ),
                            child: SizedBox(
                              width: 38,
                              height: 38,
                              child: Center(
                                child: Text(
                                  'M',
                                  style: TextStyle(
                                    color: theme.colorScheme.onPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            AppConstants.appName,
                            style: theme.textTheme.titleLarge,
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: _handleLogin,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _slides.length,
                      onPageChanged: (index) {
                        setState(() => _currentPage = index);
                      },
                      itemBuilder: (context, index) {
                        return _SlideView(slide: _slides[index]);
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List<Widget>.generate(_slides.length, (index) {
                      final isActive = index == _currentPage;
                      return Semantics(
                        label: 'Page ${index + 1} of ${_slides.length}',
                        selected: isActive,
                        child: AnimatedContainer(
                          duration: AppConstants.animationDuration,
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          height: 10,
                          width: isActive ? 34 : 10,
                          decoration: BoxDecoration(
                            color: isActive
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline,
                            borderRadius: AppRadius.fullBorder,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  if (_isLastPage) ...<Widget>[
                    AppButton(
                      label: 'Get Started',
                      icon: Icons.rocket_launch_rounded,
                      isLarge: true,
                      isExpanded: true,
                      onPressed: _handleGetStarted,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Log In to My Account',
                      icon: Icons.login_rounded,
                      variant: AppButtonVariant.outlined,
                      isLarge: true,
                      isExpanded: true,
                      onPressed: _handleLogin,
                    ),
                  ] else ...<Widget>[
                    Row(
                      children: <Widget>[
                        if (_currentPage > 0) ...<Widget>[
                          Expanded(
                            child: AppButton(
                              label: 'Back',
                              icon: Icons.arrow_back_rounded,
                              variant: AppButtonVariant.outlined,
                              isLarge: true,
                              onPressed: () => _goToPage(_currentPage - 1),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                        ],
                        Expanded(
                          flex: 2,
                          child: AppButton(
                            label: 'Next',
                            icon: Icons.arrow_forward_rounded,
                            isLarge: true,
                            onPressed: () => _goToPage(_currentPage + 1),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: _handleLogin,
                      child: const Text('Already have an account? Log In'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? theme.colorScheme.primary : slide.accentColor;

    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          const SizedBox(height: AppSpacing.xl),
          DecoratedBox(
            decoration: BoxDecoration(
              color: accent.withAlpha(isDark ? 48 : 24),
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withAlpha(isDark ? 120 : 60),
                width: 2,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              child: Icon(
                slide.icon,
                size: 76,
                color: accent,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          DecoratedBox(
            decoration: BoxDecoration(
              color: accent.withAlpha(isDark ? 48 : 24),
              borderRadius: AppRadius.fullBorder,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Text(
                slide.badgeLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Text(
              slide.description,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
