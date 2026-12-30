import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/features/admin/domain/entities/admin_user.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_search_bar.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Admin user administration screen with search, role/status filters,
/// activation/deactivation, secure role management, and detailed user info.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({
    this.adminController,
    super.key,
  });

  final AdminController? adminController;

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final AdminController _controller;
  late final bool _ownsController;
  String _query = '';
  String? _roleFilter;
  bool? _activeFilter;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.adminController == null;
    _controller = widget.adminController ?? AdminController();
    _controller.startLiveSync();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _roleFilter = null;
      _activeFilter = null;
    });
  }

  Future<void> _showUserDetailSheet(AdminUser user) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    AppAvatar(name: user.displayName, radius: 30),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            user.displayName,
                            style: theme.textTheme.headlineSmall,
                          ),
                          Text(user.email, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    AppStatusBadge(
                      label: user.roleLabel,
                      tone: switch (user.role) {
                        'admin' => AppStatusTone.warning,
                        'mentor' => AppStatusTone.info,
                        _ => AppStatusTone.neutral,
                      },
                      icon: Icons.badge_outlined,
                    ),
                    AppStatusBadge(
                      label: user.isActive ? 'Active' : 'Inactive',
                      tone: user.isActive
                          ? AppStatusTone.success
                          : AppStatusTone.error,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                if (user.phone.isNotEmpty)
                  Text('Phone: ${user.phone}', style: theme.textTheme.bodyLarge),
                Text(
                  'Sessions: ${user.sessionsCount}',
                  style: theme.textTheme.bodyLarge,
                ),
                if (user.createdAt != null)
                  Text(
                    'Joined: ${DateFormatter.shortDate(user.createdAt!)}',
                    style: theme.textTheme.bodyLarge,
                  ),
                const SizedBox(height: AppSpacing.lg),
                Text('Assign Role', style: theme.textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: const <String>['user', 'mentor', 'admin']
                      .map(
                        (role) => ChoiceChip(
                          label: Text(
                            role[0].toUpperCase() + role.substring(1),
                          ),
                          selected: user.role == role,
                          onSelected: (_) async {
                            Navigator.of(sheetContext).pop();
                            await _controller.setUserRole(user.id, role);
                            if (!mounted) {
                              return;
                            }
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${user.displayName} role updated to ${role[0].toUpperCase()}${role.substring(1)}.',
                                ),
                              ),
                            );
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    AppButton(
                      label: user.isActive ? 'Deactivate' : 'Activate',
                      icon: user.isActive
                          ? Icons.block_rounded
                          : Icons.check_circle_outline_rounded,
                      variant: user.isActive
                          ? AppButtonVariant.outlined
                          : AppButtonVariant.primary,
                      onPressed: () async {
                        Navigator.of(sheetContext).pop();
                        await _controller.setUserActive(
                          user.id,
                          !user.isActive,
                        );
                        if (!mounted) {
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${user.displayName} ${user.isActive ? 'deactivated' : 'activated'}.',
                            ),
                          ),
                        );
                      },
                    ),
                    AppButton(
                      label: 'Close',
                      variant: AppButtonVariant.text,
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final trimmed = _query.trim().toLowerCase();

    return ResponsiveContentContainer(
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final filtered = _controller.users.where((user) {
            if (_roleFilter != null && user.role != _roleFilter) {
              return false;
            }
            if (_activeFilter != null && user.isActive != _activeFilter) {
              return false;
            }
            if (trimmed.isNotEmpty) {
              final matches = user.displayName.toLowerCase().contains(trimmed) ||
                  user.email.toLowerCase().contains(trimmed) ||
                  user.roleLabel.toLowerCase().contains(trimmed);
              if (!matches) {
                return false;
              }
            }
            return true;
          }).toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const AppSectionHeader(
                title: 'User Administration',
                subtitle:
                    'View, filter, activate/deactivate accounts, and manage user roles.',
              ),
              const SizedBox(height: AppSpacing.md),
              AppSearchBar(
                controller: _searchController,
                hintText: 'Search by name, email, or role...',
                onChanged: (value) => setState(() => _query = value),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    ChoiceChip(
                      label: const Text('All Roles'),
                      selected: _roleFilter == null,
                      onSelected: (_) => setState(() => _roleFilter = null),
                    ),
                    for (final role in const <String>['user', 'mentor', 'admin']) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      ChoiceChip(
                        label: Text(role[0].toUpperCase() + role.substring(1)),
                        selected: _roleFilter == role,
                        onSelected: (selected) => setState(
                          () => _roleFilter = selected ? role : null,
                        ),
                      ),
                    ],
                    const SizedBox(width: AppSpacing.md),
                    FilterChip(
                      label: const Text('Active'),
                      selected: _activeFilter == true,
                      onSelected: (selected) => setState(
                        () => _activeFilter = selected ? true : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    FilterChip(
                      label: const Text('Inactive'),
                      selected: _activeFilter == false,
                      onSelected: (selected) => setState(
                        () => _activeFilter = selected ? false : null,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateView(
                        icon: Icons.person_off_outlined,
                        title: 'No matching users',
                        message:
                            'Try clearing your filters to view all user accounts.',
                        actionLabel: 'Clear filters',
                        onAction: _clearFilters,
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final user = filtered[index];
                          final roleTone = switch (user.role) {
                            'admin' => AppStatusTone.warning,
                            'mentor' => AppStatusTone.info,
                            _ => AppStatusTone.neutral,
                          };

                          return AppCard(
                            onTap: () => _showUserDetailSheet(user),
                            child: Wrap(
                              spacing: AppSpacing.md,
                              runSpacing: AppSpacing.md,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                AppAvatar(name: user.displayName, radius: 26),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(minWidth: 180),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        user.displayName,
                                        style: textTheme.titleMedium,
                                      ),
                                      Text(
                                        user.email,
                                        style: textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                AppStatusBadge(
                                  label: user.roleLabel,
                                  tone: roleTone,
                                  icon: Icons.badge_outlined,
                                ),
                                AppStatusBadge(
                                  label: user.isActive ? 'Active' : 'Inactive',
                                  tone: user.isActive
                                      ? AppStatusTone.success
                                      : AppStatusTone.error,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
