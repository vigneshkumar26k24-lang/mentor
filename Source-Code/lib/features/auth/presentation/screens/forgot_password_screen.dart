import 'package:flutter/material.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';

/// Dedicated password recovery screen sending Firebase password-reset emails
/// with clear validation, success, and failure messages.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({
    required this.authController,
    required this.onBackToLogin,
    this.initialEmail = '',
    super.key,
  });

  final AuthController authController;
  final VoidCallback onBackToLogin;
  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  bool _isSubmitting = false;
  bool _hasSubmitted = false;
  String? _successMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _clearMessages(String _) {
    if (_errorMessage != null || _successMessage != null) {
      setState(() {
        _errorMessage = null;
        _successMessage = null;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) {
      return;
    }
    setState(() {
      _hasSubmitted = true;
      _errorMessage = null;
      _successMessage = null;
    });
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);
    final result = await widget.authController.sendPasswordResetEmail(
      _emailController.text,
    );
    if (!mounted) {
      return;
    }

    switch (result) {
      case Success<void>():
        setState(() {
          _isSubmitting = false;
          _successMessage = 'Password reset link sent to '
              '${_emailController.text.trim()}. Please check your inbox and '
              'spam folder.';
        });
      case ErrorResult<void>(:final failure):
        setState(() {
          _isSubmitting = false;
          _errorMessage = failure.message;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Password Recovery'),
        leading: IconButton(
          tooltip: 'Back to login',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _isSubmitting ? null : widget.onBackToLogin,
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
                            color: theme.colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.lg),
                            child: Icon(
                              Icons.lock_reset_rounded,
                              size: 40,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Forgot Your Password?',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Enter your email address and we will send you a secure '
                        'link to reset your password.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      AuthEmailField(
                        controller: _emailController,
                        textInputAction: TextInputAction.done,
                        onChanged: _clearMessages,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (_successMessage != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        AuthSuccessBanner(message: _successMessage!),
                      ],
                      if (_errorMessage != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        AuthErrorBanner(message: _errorMessage!),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: _successMessage != null
                            ? 'Resend Reset Email'
                            : 'Send Reset Email',
                        icon: Icons.send_rounded,
                        isLarge: true,
                        isExpanded: true,
                        isLoading: _isSubmitting,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Back to Log In',
                        icon: Icons.arrow_back_rounded,
                        variant: AppButtonVariant.outlined,
                        isLarge: true,
                        isExpanded: true,
                        onPressed: _isSubmitting ? null : widget.onBackToLogin,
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
