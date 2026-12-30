import 'package:flutter/material.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';

/// Email verification screen allowing newly registered or unverified users to
/// resend their verification link, refresh status, continue, or sign out.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    required this.authController,
    required this.onContinue,
    required this.onSignedOut,
    super.key,
  });

  final AuthController authController;
  final VoidCallback onContinue;
  final VoidCallback onSignedOut;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  bool _isChecking = false;
  bool _isResending = false;
  bool _isSigningOut = false;
  String? _successMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.authController.emailVerificationSent) {
      final email = widget.authController.currentUser?.email ?? 'your email';
      _successMessage =
          'A verification email has been sent to $email. Open the link to '
          'verify your account.';
    }
  }

  Future<void> _resendEmail() async {
    if (_isResending) {
      return;
    }
    setState(() {
      _isResending = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final result = await widget.authController.sendEmailVerification();
    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<void>():
        final email = widget.authController.currentUser?.email ?? 'your email';
        setState(() {
          _isResending = false;
          _successMessage = 'Verification email sent to $email. '
              'Please check your inbox and spam folder.';
        });
      case ErrorResult<void>(:final failure):
        setState(() {
          _isResending = false;
          _errorMessage = failure.message;
        });
    }
  }

  Future<void> _checkStatus() async {
    if (_isChecking) {
      return;
    }
    setState(() {
      _isChecking = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final result = await widget.authController.refreshEmailVerification();
    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<bool>(:final data):
        setState(() => _isChecking = false);
        if (data) {
          setState(() {
            _successMessage = 'Your email address is verified! Continuing...';
          });
          widget.onContinue();
        } else {
          setState(() {
            _errorMessage = 'Your email is not verified yet. Please click the '
                'link in your inbox and try again.';
          });
        }
      case ErrorResult<bool>(:final failure):
        setState(() {
          _isChecking = false;
          _errorMessage = failure.message;
        });
    }
  }

  Future<void> _signOut() async {
    if (_isSigningOut) {
      return;
    }
    setState(() {
      _isSigningOut = true;
      _errorMessage = null;
      _successMessage = null;
    });

    final result = await widget.authController.signOut();
    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<void>():
        setState(() => _isSigningOut = false);
        widget.onSignedOut();
      case ErrorResult<void>(:final failure):
        setState(() {
          _isSigningOut = false;
          _errorMessage = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = widget.authController.currentUser?.email ??
        widget.authController.currentProfile?.email ??
        'your email address';
    final busy = _isChecking || _isResending || _isSigningOut;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify Email'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Icon(
                            Icons.mark_email_unread_outlined,
                            size: 42,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Check Your Inbox',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'We use email verification to keep $email secure. '
                      'Tap the link in the email, then press the button below.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (_successMessage != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      AuthSuccessBanner(message: _successMessage!),
                    ],
                    if (_errorMessage != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.lg),
                      AuthErrorBanner(message: _errorMessage!),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    AppButton(
                      label: "I've Verified My Email",
                      icon: Icons.verified_outlined,
                      isLarge: true,
                      isExpanded: true,
                      isLoading: _isChecking,
                      onPressed: busy ? null : _checkStatus,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Resend Verification Email',
                      icon: Icons.email_outlined,
                      variant: AppButtonVariant.outlined,
                      isLarge: true,
                      isExpanded: true,
                      isLoading: _isResending,
                      onPressed: busy ? null : _resendEmail,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton.icon(
                      onPressed: busy ? null : widget.onContinue,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                      label: const Text('Continue to Workspace for Now'),
                    ),
                    TextButton.icon(
                      onPressed: busy ? null : _signOut,
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: const Text('Log Out'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
