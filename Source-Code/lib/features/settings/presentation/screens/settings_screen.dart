import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Application settings screen (theme mode, app metadata).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    required this.themeController,
    super.key,
  });

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ResponsiveContentContainer(
      maxWidth: 800,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const AppSectionHeader(
              title: 'Settings',
              subtitle: 'Customize Mentorio appearance and review app info.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: ListenableBuilder(
                listenable: themeController,
                builder: (context, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Appearance', style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Choose how Mentorio renders on Android and Web.',
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SegmentedButton<ThemeMode>(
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
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('About', style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  _InfoRow(label: 'Application', value: AppConstants.appName),
                  const Divider(),
                  _InfoRow(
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
          ],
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
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: textTheme.bodyMedium)),
          Text(value, style: textTheme.labelLarge),
        ],
      ),
    );
  }
}
