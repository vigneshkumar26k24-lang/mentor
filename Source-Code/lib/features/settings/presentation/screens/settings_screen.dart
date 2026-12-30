import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';
import 'package:provider/provider.dart';

/// Accessible settings screen with theme mode, text-size presets, and app info.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.themeController,
    super.key,
  });

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return ResponsiveContentContainer(
      maxWidth: 840,
      child: SingleChildScrollView(
        child: ListenableBuilder(
          listenable: themeController,
          builder: (context, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const AppSectionHeader(
                  title: 'Settings',
                  subtitle:
                      'Adjust contrast theme, text size, and view app details.',
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.palette_outlined,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text('Appearance', style: textTheme.titleLarge),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Choose Light for daytime readability or Dark to reduce glare.',
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const <ButtonSegment<ThemeMode>>[
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto_rounded),
                              label: Text('System'),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_rounded),
                              label: Text('Light'),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_rounded),
                              label: Text('Dark'),
                            ),
                          ],
                          selected: <ThemeMode>{themeController.themeMode},
                          onSelectionChanged: (selection) {
                            themeController.setThemeMode(selection.first);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.text_fields_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text('Text Size', style: textTheme.titleLarge),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Enlarge fonts across every screen for easier reading.',
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: AppTextScale.values.map((scale) {
                          final selected = themeController.textScale == scale;
                          return ChoiceChip(
                            selected: selected,
                            showCheckmark: true,
                            label: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.xxs,
                              ),
                              child: Text(scale.label),
                            ),
                            onSelected: (_) =>
                                themeController.setTextScale(scale),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer
                              .withAlpha(theme.brightness == Brightness.dark ? 70 : 120),
                          borderRadius: AppRadius.mdBorder,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.visibility_outlined,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Preview: Clear, comfortable reading text (${themeController.textScale.label}).',
                                  style: textTheme.bodyLarge,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Consumer<UserRoleController>(
                  builder: (context, roleController, _) {
                    final authController = context.read<AuthController>();
                    final signedInEmail = authController.currentUser?.email;
                    return AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                roleController.isAdmin
                                    ? Icons.admin_panel_settings_outlined
                                    : Icons.person_outline_rounded,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Account',
                                  style: textTheme.titleLarge,
                                ),
                              ),
                              AppStatusBadge(
                                label: roleController.isAdmin ? 'Admin' : 'User',
                                tone: roleController.isAdmin
                                    ? AppStatusTone.info
                                    : AppStatusTone.success,
                                icon: roleController.isAdmin
                                    ? Icons.verified_user_outlined
                                    : Icons.person_rounded,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            signedInEmail != null
                                ? 'Signed in as $signedInEmail (${roleController.role.label}).'
                                : 'Active workspace: ${roleController.role.label}. Sign out to switch accounts.',
                            style: textTheme.bodyMedium,
                          ),
                          if (authController.isFirebaseConfigured &&
                              !authController.isEmailVerified) ...<Widget>[
                            const SizedBox(height: AppSpacing.md),
                            AppButton(
                              label: 'Verify Email Address',
                              icon: Icons.mark_email_unread_outlined,
                              variant: AppButtonVariant.tonal,
                              isExpanded: true,
                              onPressed: () =>
                                  context.go(AppRoutes.verifyEmail),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          AppButton(
                            label: 'Reset Password',
                            icon: Icons.lock_reset_rounded,
                            variant: AppButtonVariant.text,
                            isExpanded: true,
                            onPressed: () =>
                                context.go(AppRoutes.forgotPassword),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          AppButton(
                            label: 'Sign Out & Switch Account',
                            icon: Icons.logout_rounded,
                            variant: AppButtonVariant.outlined,
                            isExpanded: true,
                            onPressed: () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final result = await authController.signOut();
                              if (!context.mounted) {
                                return;
                              }
                              switch (result) {
                                case Success<void>():
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'You have been signed out successfully.',
                                      ),
                                    ),
                                  );
                                  context.go(AppRoutes.authEntry);
                                case ErrorResult<void>(:final failure):
                                  messenger.showSnackBar(
                                    SnackBar(content: Text(failure.message)),
                                  );
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.info_outline_rounded,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Text('About', style: textTheme.titleLarge),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const _InfoRow(
                        label: 'Application',
                        value: AppConstants.appName,
                      ),
                      const Divider(),
                      const _InfoRow(
                        label: 'Version',
                        value: AppConstants.appVersion,
                      ),
                      const Divider(),
                      const _InfoRow(
                        label: 'Platforms',
                        value: 'Android & Web (Material 3)',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            Text(label, style: textTheme.bodyLarge),
            Text(value, style: textTheme.titleSmall),
          ],
        ),
      ),
    );
  }
}
