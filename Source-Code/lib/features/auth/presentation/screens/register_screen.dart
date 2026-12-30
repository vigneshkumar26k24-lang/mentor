import 'package:flutter/material.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/validators.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';

/// Registration ("Get Started") screen creating a **normal user** account
/// with name, email, phone, and password fields.
///
/// Profiles are persisted to Cloud Firestore (`users/{uid}`) with `role: 'user'`
/// and `isAdmin: false`. Administrator accounts cannot be self-registered and
/// are blocked by both client code and `firestore.rules`.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    required this.authController,
    required this.onAccountCreated,
    required this.onNavigateToLogin,
    super.key,
  });

  final AuthController authController;
  final ValueChanged<UserRole> onAccountCreated;
  final VoidCallback onNavigateToLogin;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isSubmitting = false;
  bool _hasSubmitted = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _clearError(String _) {
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    }
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match.';
    }
    return null;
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
    final result = await widget.authController.signUp(
      displayName: _nameController.text,
      email: _emailController.text,
      phone: _phoneController.text,
      password: _passwordController.text,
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
        widget.onAccountCreated(data);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create User Account'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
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
                      Text(
                        'Join ${AppConstants.appName}',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Fill in your details below to create a standard user account.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer
                              .withAlpha(isDark ? 60 : 120),
                          borderRadius: AppRadius.mdBorder,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Icon(
                                Icons.shield_outlined,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'All self-registered accounts are created as '
                                  'standard Users. Admin access is assigned '
                                  'only by authorized administrators.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const <String>[AutofillHints.name],
                        style: theme.textTheme.bodyLarge,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          hintText: 'Alex Morgan',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: (value) => Validators.minLength(
                          value,
                          2,
                          fieldName: 'Full name',
                        ),
                        onChanged: _clearError,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AuthEmailField(
                        controller: _emailController,
                        onChanged: _clearError,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[
                          AutofillHints.telephoneNumber,
                        ],
                        style: theme.textTheme.bodyLarge,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          hintText: '+1 555 010 2030',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        validator: Validators.phone,
                        onChanged: _clearError,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AuthPasswordField(
                        controller: _passwordController,
                        hintText: 'Minimum 6 characters',
                        textInputAction: TextInputAction.next,
                        onChanged: _clearError,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AuthPasswordField(
                        controller: _confirmPasswordController,
                        labelText: 'Confirm Password',
                        hintText: 'Re-enter your password',
                        prefixIcon: Icons.verified_user_outlined,
                        validator: _validateConfirmPassword,
                        onChanged: _clearError,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (_errorMessage != null) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        AuthErrorBanner(message: _errorMessage!),
                      ],
                      if (!widget.authController.isFirebaseConfigured) ...<Widget>[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Demo mode: Firebase is not configured; profile is '
                          'stored locally for preview.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      AppButton(
                        label: 'Create Account',
                        icon: Icons.check_circle_outline_rounded,
                        isLarge: true,
                        isExpanded: true,
                        isLoading: _isSubmitting,
                        onPressed: _submit,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Already have an account? Log In',
                        icon: Icons.login_rounded,
                        variant: AppButtonVariant.text,
                        isExpanded: true,
                        onPressed:
                            _isSubmitting ? null : widget.onNavigateToLogin,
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
