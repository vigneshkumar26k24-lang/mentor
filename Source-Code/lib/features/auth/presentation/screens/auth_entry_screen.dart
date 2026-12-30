import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';

/// Sign-in landing screen presenting separate User and Administrator flows.
class AuthEntryScreen extends StatelessWidget {
  const AuthEntryScreen({
    required this.onUserLogin,
    required this.onAdminLogin,
    required this.onRegister,
    super.key,
  });

  final VoidCallback onUserLogin;
  final VoidCallback onAdminLogin;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final adminAccent = isDark ? AppColors.secondaryLight : AppColors.secondary;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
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
                    'Welcome to ${AppConstants.appName}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Choose how you would like to sign in.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.person_outline_rounded,
                              color: theme.colorScheme.primary,
                              size: 28,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Normal User',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  Text(
                                    'Find mentors, book sessions, and track '
                                    'your progress.',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: 'User Login',
                          icon: Icons.login_rounded,
                          isLarge: true,
                          isExpanded: true,
                          onPressed: onUserLogin,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              Icons.admin_panel_settings_outlined,
                              color: adminAccent,
                              size: 28,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'Administrator',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  Text(
                                    'Manage users, mentors, and platform '
                                    'sessions.',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label: 'Admin Portal Login',
                          icon: Icons.shield_outlined,
                          variant: AppButtonVariant.outlined,
                          isLarge: true,
                          isExpanded: true,
                          onPressed: onAdminLogin,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextButton.icon(
                    onPressed: onRegister,
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
                    label: const Text('New here? Create a User Account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
