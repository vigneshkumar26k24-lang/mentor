import 'package:flutter/material.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';

/// Dedicated administrator login experience.
///
/// Unlike the normal-user login, credentials are only accepted after Firebase
/// confirms administrator privileges via custom claims or the user's
/// `users/{uid}` Firestore role document. A normal account is signed back out
/// and shown a clear access-denied message.
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({
    required this.authController,
    required this.onAuthenticated,
    required this.onNavigateToUserLogin,
    required this.onNavigateToAuthEntry,
    this.onForgotPassword,
    super.key,
  });

  final AuthController authController;
  final ValueChanged<UserRole> onAuthenticated;
  final VoidCallback onNavigateToUserLogin;
  final VoidCallback onNavigateToAuthEntry;
  final VoidCallback? onForgotPassword;

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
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
      expectedRole: UserRole.admin,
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
    final isDark = theme.brightness == Brightness.dark;
    final adminAccent = isDark ? AppColors.secondaryLight : AppColors.secondary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Portal Login'),
        leading: IconButton(
          tooltip: 'Back to sign-in options',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _isSubmitting ? null : widget.onNavigateToAuthEntry,
        ),
      ),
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
                            color: adminAccent,
                            borderRadius: AppRadius.mdBorder,
                          ),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: Center(
                              child: Icon(
                                Icons.admin_panel_settings_rounded,
                                color: theme.colorScheme.onSecondary,
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Administrator Sign In',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Sign in with an administrator account to manage '
                        '${AppConstants.appName}.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: adminAccent.withAlpha(isDark ? 32 : 18),
                          borderRadius: AppRadius.mdBorder,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.verified_user_outlined,
                                color: adminAccent,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Admin access is verified with Firebase '
                                  'Authentication and server-side role claims.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: adminAccent,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
                          'Demo mode: Firebase is not configured; local admin '
                          'preview is enabled.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: 'Sign In to Admin Portal',
                        icon: Icons.shield_outlined,
                        isLarge: true,
                        isExpanded: true,
                        isLoading: _isSubmitting,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Not an administrator? User Login',
                        icon: Icons.person_outline_rounded,
                        variant: AppButtonVariant.outlined,
                        isLarge: true,
                        isExpanded: true,
                        onPressed:
                            _isSubmitting ? null : widget.onNavigateToUserLogin,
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
