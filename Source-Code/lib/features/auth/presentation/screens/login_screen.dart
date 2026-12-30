import 'package:flutter/material.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/validators.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';

/// Clean, senior-friendly login screen supporting both Firebase Auth (when
/// configured) and immediate local workspace access during development.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    required this.firebaseService,
    required this.roleController,
    required this.onAuthenticated,
    required this.onNavigateToRegister,
    required this.onViewOnboarding,
    super.key,
  });

  final FirebaseService firebaseService;
  final UserRoleController roleController;
  final ValueChanged<UserRole> onAuthenticated;
  final VoidCallback onNavigateToRegister;
  final VoidCallback onViewOnboarding;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  UserRole _selectedRole = UserRole.user;

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.roleController.role;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);

    if (widget.firebaseService.isInitialized) {
      final result =
          await widget.firebaseService.auth.signInWithEmailAndPassword(
        email: _emailController.text,
        password: _passwordController.text,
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
    widget.onAuthenticated(_selectedRole);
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
                        'Enter your email and password to continue.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.xl),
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
                        textInputAction: TextInputAction.done,
                        style: theme.textTheme.bodyLarge,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          hintText: 'Enter your password',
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
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Continue as',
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
                        onPressed: _isSubmitting
                            ? null
                            : widget.onNavigateToRegister,
                      ),
                      const SizedBox(height: AppSpacing.sm),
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
