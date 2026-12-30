import 'package:flutter/material.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';

/// Normal-user login experience backed by Firebase Auth email/password.
///
/// Role selection is intentionally absent here: administrator access has its
/// own dedicated [AdminLoginScreen] and is verified server-side.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.authController,
    required this.onAuthenticated,
    required this.onNavigateToRegister,
    required this.onNavigateToAdminLogin,
    required this.onViewOnboarding,
    this.onForgotPassword,
    super.key,
  });

  final AuthController authController;
  final ValueChanged<UserRole> onAuthenticated;
  final VoidCallback onNavigateToRegister;
  final VoidCallback onNavigateToAdminLogin;
  final VoidCallback onViewOnboarding;
  final VoidCallback? onForgotPassword;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isSubmitting = false;
  bool _hasSubmitted = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearError(String _) {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _hasSubmitted = true;
      _errorMessage = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await widget.authController.signIn(
      email: _emailController.text,
      password: _passwordController.text,
      expectedRole: UserRole.user,
    );
    if (!mounted) {
      return;
    }

    switch (result) {
      case ErrorResult<UserRole>(:final failure):
        setState(() {
          _isSubmitting = false;
          _errorMessage = failure.message;
        });
      case Success<UserRole>(:final data):
        setState(() => _isSubmitting = false);
        widget.onAuthenticated(data);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _hasSubmitted
                      ? AutovalidateMode.always
                      : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: AppRadius.mdBorder,
                          ),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: Center(
                              child: Text(
                                'M',
                                style: TextStyle(
                                  color: theme.colorScheme.onPrimary,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Log In to ${AppConstants.appName}',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Sign in with your email and password to access '
                        'your mentorship workspace.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AuthEmailField(
                        controller: _emailController,
                        onChanged: _clearError,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AuthPasswordField(
                        controller: _passwordController,
                        onChanged: _clearError,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isSubmitting
                              ? null
                              : () {
                                  if (widget.onForgotPassword != null) {
                                    widget.onForgotPassword!();
                                  } else {
                                    showForgotPasswordDialog(
                                      context: context,
                                      authController: widget.authController,
                                      initialEmail:
                                          _emailController.text.trim(),
                                    );
                                  }
                                },
                          child: const Text('Forgot password?'),
                        ),
                      ),
                      if (_errorMessage != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        AuthErrorBanner(message: _errorMessage!),
                      ],
                      if (!widget.authController.isFirebaseConfigured) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Demo mode: Firebase is not configured; local '
                          'workspace access is enabled.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: 'Log In',
                        icon: Icons.login_rounded,
                        isLarge: true,
                        isExpanded: true,
                        isLoading: _isSubmitting,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Get Started (Create Account)',
                        icon: Icons.person_add_alt_1_rounded,
                        variant: AppButtonVariant.outlined,
                        isLarge: true,
                        isExpanded: true,
                        onPressed:
                            _isSubmitting ? null : widget.onNavigateToRegister,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton.icon(
                        onPressed: _isSubmitting
                            ? null
                            : widget.onNavigateToAdminLogin,
                        icon: const Icon(
                          Icons.admin_panel_settings_outlined,
                          size: 20,
                        ),
                        label: const Text('Administrator? Admin Portal Login'),
                      ),
                      TextButton.icon(
                        onPressed: widget.onViewOnboarding,
                        icon: const Icon(Icons.info_outline_rounded, size: 20),
                        label: const Text('View Welcome Guide'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
