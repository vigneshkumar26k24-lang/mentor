import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/onboarding/presentation/controllers/onboarding_controller.dart';

/// Animated Mentorio splash screen introducing the brand before routing
/// smoothly to onboarding (first visit) or login (returning user).
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    required this.onboardingController,
    required this.onContinueToOnboarding,
    required this.onContinueToLogin,
    this.hasPersistedSession = false,
    this.onContinueToApp,
    this.displayDuration = const Duration(milliseconds: 1800),
    super.key,
  });

  final OnboardingController onboardingController;
  final VoidCallback onContinueToOnboarding;
  final VoidCallback onContinueToLogin;
  final bool hasPersistedSession;
  final VoidCallback? onContinueToApp;
  final Duration displayDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _navigationTimer;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.84, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );
    _animationController.forward();

    _navigationTimer = Timer(widget.displayDuration, _navigateNext);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  void _navigateNext() {
    if (!mounted || _navigated) {
      return;
    }
    _navigated = true;
    _navigationTimer?.cancel();
    if (widget.hasPersistedSession && widget.onContinueToApp != null) {
      widget.onContinueToApp!();
      return;
    }
    if (widget.onboardingController.isCompleted) {
      widget.onContinueToLogin();
    } else {
      widget.onContinueToOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              AppColors.primaryDark,
              AppColors.primary,
              AppColors.secondary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: <Widget>[
              // Subtle decorative glow rings.
              Positioned(
                top: -80,
                right: -60,
                child: _GlowCircle(
                  size: 260,
                  color: Colors.white.withAlpha(22),
                ),
              ),
              Positioned(
                bottom: -100,
                left: -70,
                child: _GlowCircle(
                  size: 300,
                  color: AppColors.secondaryLight.withAlpha(28),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const _MentorioLogoEmblem(),
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            AppConstants.appName,
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: Colors.white,
                              fontSize: 40,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Text(
                              AppConstants.appTagline,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: Colors.white.withAlpha(235),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxl),
                          const SizedBox(
                            width: 34,
                            height: 34,
                            child: CircularProgressIndicator(
                              strokeWidth: 3.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextButton(
                            onPressed: _navigateNext,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Tap to continue'),
                          ),
                        ],
                      ),
                    ),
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

class _MentorioLogoEmblem extends StatelessWidget {
  const _MentorioLogoEmblem();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withAlpha(55),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: SizedBox(
        width: 112,
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            const Text(
              'M',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 60,
                fontWeight: FontWeight.w900,
                height: 1,
              ),
            ),
            Positioned(
              top: 16,
              right: 22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.secondaryLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const SizedBox(width: 16, height: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({
    required this.size,
    required this.color,
  });

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
      child: SizedBox(width: size, height: size),
    );
  }
}
