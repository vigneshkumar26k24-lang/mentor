import 'package:flutter/material.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/validators.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';

/// Registration ("Get Started") screen creating a Mentorio account via
/// Firebase Auth (when configured) or launching directly into the workspace.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    required this.firebaseService,
    required this.roleController,
    required this.onAccountCreated,
    required this.onNavigateToLogin,
    super.key,
  });

  final FirebaseService firebaseService;
  final UserRoleController roleController;
  final ValueChanged<UserRole> onAccountCreated;
  final VoidCallback onNavigateToLogin;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  UserRole _selectedRole = UserRole.user;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);

    if (widget.firebaseService.isInitialized) {
      final result =
          await widget.firebaseService.auth.signUpWithEmailAndPassword(
        email: _emailController.text,
        password: _passwordController.text,
        displayName: _nameController.text,
      );

      if (!mounted) {
        return;
      }

      final failureMessage = result.fold<String?>(
        onSuccess: (_) => null,
        onFailure: (failure) => failure.message,
      );

      if (failureMessage != null) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failureMessage)),
        );
        return;
      }
    }

    await widget.roleController.setRole(_selectedRole);

    if (!mounted) {
      return;
    }

    setState(() => _isSubmitting = false);
    widget.onAccountCreated(_selectedRole);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Get Started'),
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        'Create Your ${AppConstants.appName} Account',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Set up your profile in under a minute.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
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
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        style: theme.textTheme.bodyLarge,
                        decoration: const InputDecoration(
                          labelText: 'Email Address',
                          hintText: 'you@example.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: Validators.email,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        style: theme.textTheme.bodyLarge,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          hintText: 'Minimum 6 characters',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) => Validators.minLength(
                          value,
                          6,
                          fieldName: 'Password',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        style: theme.textTheme.bodyLarge,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Confirm Password',
                          hintText: 'Re-enter your password',
                          prefixIcon: Icon(Icons.verified_user_outlined),
                        ),
                        validator: (value) {
                          if (value != _passwordController.text) {
                            return 'Passwords do not match.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Account Type',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SegmentedButton<UserRole>(
                        segments: const <ButtonSegment<UserRole>>[
                          ButtonSegment<UserRole>(
                            value: UserRole.user,
                            icon: Icon(Icons.person_outline_rounded),
                            label: Text('User'),
                          ),
                          ButtonSegment<UserRole>(
                            value: UserRole.admin,
                            icon: Icon(Icons.admin_panel_settings_outlined),
                            label: Text('Admin'),
                          ),
                        ],
                        selected: <UserRole>{_selectedRole},
                        onSelectionChanged: (selection) {
                          setState(() => _selectedRole = selection.first);
                        },
                      ),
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
