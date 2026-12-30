import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';

/// Navigation item descriptor shared by mobile bottom navigation,
/// tablet rail, and desktop/Web sidebar.
class AppNavDestination {
  const AppNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
}

/// Adaptive, senior-friendly Material 3 navigation shell:
/// - Mobile (`< 600px`): tall 76dp bottom [NavigationBar]
/// - Tablet (`600–1023px`): compact [NavigationRail]
/// - Desktop / Web (`>= 1024px`): dedicated 264px sidebar with role header
///   and optional footer action (e.g. role switch).
class AppScaffoldShell extends StatelessWidget {
  const AppScaffoldShell({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.roleLabel = 'User Workspace',
    this.accentColor,
    this.appBarTitle,
    this.actions,
    this.sidebarFooter,
    this.floatingActionButton,
    super.key,
  });

  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;
  final String roleLabel;
  final Color? accentColor;
  final String? appBarTitle;
  final List<Widget>? actions;
  final Widget? sidebarFooter;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final screenType = Responsive.of(context);
    final isMobile = screenType == DeviceScreenType.mobile;
    final isDesktop = screenType == DeviceScreenType.desktop;
    final theme = Theme.of(context);
    final effectiveAccent = accentColor ?? theme.colorScheme.primary;
    final title = appBarTitle ?? destinations[selectedIndex].label;

    if (isMobile) {
      return Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                roleLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: effectiveAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          actions: actions,
        ),
        body: SafeArea(child: body),
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: theme.colorScheme.outline, width: 1.5),
            ),
          ),
          child: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            indicatorColor: effectiveAccent.withAlpha(36),
            destinations: destinations
                .map(
                  (destination) => NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(
                      destination.selectedIcon,
                      color: effectiveAccent,
                    ),
                    label: destination.label,
                    tooltip: destination.label,
                  ),
                )
                .toList(),
          ),
        ),
      );
    }

    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        child: Row(
          children: <Widget>[
            if (isDesktop)
              _WebSidebar(
                destinations: destinations,
                selectedIndex: selectedIndex,
                onDestinationSelected: onDestinationSelected,
                roleLabel: roleLabel,
                accentColor: effectiveAccent,
                footer: sidebarFooter,
              )
            else
              NavigationRail(
                selectedIndex: selectedIndex,
                onDestinationSelected: onDestinationSelected,
                labelType: NavigationRailLabelType.all,
                indicatorColor: effectiveAccent.withAlpha(36),
                selectedIconTheme: IconThemeData(
                  color: effectiveAccent,
                  size: AppTouchTargets.iconSize,
                ),
                selectedLabelTextStyle: theme.textTheme.labelSmall?.copyWith(
                  color: effectiveAccent,
                  fontWeight: FontWeight.w700,
                ),
                leading: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: _BrandBadge(accentColor: effectiveAccent),
                ),
                trailing: sidebarFooter != null
                    ? Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.lg,
                            ),
                            child: sidebarFooter,
                          ),
                        ),
                      )
                    : null,
                destinations: destinations
                    .map(
                      (destination) => NavigationRailDestination(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.selectedIcon),
                        label: Text(destination.label),
                      ),
                    )
                    .toList(),
              ),
            const VerticalDivider(width: 1.5),
            Expanded(
              child: Column(
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      border: Border(
                        bottom: BorderSide(
                          color: theme.colorScheme.outline,
                          width: 1.5,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              title,
                              style: theme.textTheme.headlineSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (actions != null) ...actions!,
                        ],
                      ),
                    ),
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WebSidebar extends StatelessWidget {
  const _WebSidebar({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.roleLabel,
    required this.accentColor,
    this.footer,
  });

  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String roleLabel;
  final Color accentColor;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: 268,
      child: ColoredBox(
        color: theme.colorScheme.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Row(
                children: <Widget>[
                  _BrandBadge(accentColor: accentColor),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          AppConstants.appName,
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          roleLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: accentColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.md),
                itemCount: destinations.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final destination = destinations[index];
                  final isSelected = index == selectedIndex;

                  return _SidebarNavItem(
                    destination: destination,
                    isSelected: isSelected,
                    accentColor: accentColor,
                    onTap: () => onDestinationSelected(index),
                  );
                },
              ),
            ),
            if (footer != null) ...<Widget>[
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: footer,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SidebarNavItem extends StatelessWidget {
  const _SidebarNavItem({
    required this.destination,
    required this.isSelected,
    required this.accentColor,
    required this.onTap,
  });

  final AppNavDestination destination;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground =
        isSelected ? accentColor : theme.colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: isSelected,
      label: destination.label,
      child: Material(
        color: isSelected ? accentColor.withAlpha(28) : Colors.transparent,
        borderRadius: AppRadius.mdBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.mdBorder,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppTouchTargets.buttonHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: <Widget>[
                  AnimatedContainer(
                    duration: AppConstants.animationDuration,
                    width: 4,
                    height: isSelected ? 26 : 0,
                    margin: const EdgeInsets.only(right: AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: accentColor,
                      borderRadius: AppRadius.fullBorder,
                    ),
                  ),
                  Icon(
                    isSelected ? destination.selectedIcon : destination.icon,
                    size: AppTouchTargets.iconSize,
                    color: foreground,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      destination.label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: isSelected
                            ? accentColor
                            : theme.colorScheme.onSurface,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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

class _BrandBadge extends StatelessWidget {
  const _BrandBadge({required this.accentColor});

  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accentColor,
        borderRadius: AppRadius.mdBorder,
      ),
      child: SizedBox(
        width: 46,
        height: 46,
        child: Center(
          child: Text(
            'M',
            style: TextStyle(
              color: isDark ? const Color(0xFF0B1220) : Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
