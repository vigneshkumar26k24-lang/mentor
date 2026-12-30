import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_search_bar.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

class _AdminUserItem {
  const _AdminUserItem({
    required this.name,
    required this.email,
    required this.roleLabel,
    required this.isActive,
  });

  final String name;
  final String email;
  final String roleLabel;
  final bool isActive;
}

/// Admin user management screen with search and accessible status badges.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  static const List<_AdminUserItem> _users = <_AdminUserItem>[
    _AdminUserItem(
      name: 'Alex Morgan',
      email: 'alex.morgan@mentorio.example',
      roleLabel: 'User',
      isActive: true,
    ),
    _AdminUserItem(
      name: 'Priya Nair',
      email: 'priya.nair@mentorio.example',
      roleLabel: 'Mentor',
      isActive: true,
    ),
    _AdminUserItem(
      name: 'Daniel Brooks',
      email: 'daniel.brooks@mentorio.example',
      roleLabel: 'Mentor',
      isActive: true,
    ),
    _AdminUserItem(
      name: 'Samira Khan',
      email: 'samira.khan@mentorio.example',
      roleLabel: 'Admin',
      isActive: true,
    ),
    _AdminUserItem(
      name: 'Lucas Meyer',
      email: 'lucas.meyer@mentorio.example',
      roleLabel: 'User',
      isActive: false,
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final trimmed = _query.trim().toLowerCase();
    final filtered = trimmed.isEmpty
        ? _users
        : _users.where((user) {
            return user.name.toLowerCase().contains(trimmed) ||
                user.email.toLowerCase().contains(trimmed) ||
                user.roleLabel.toLowerCase().contains(trimmed);
          }).toList();

    return ResponsiveContentContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const AppSectionHeader(
            title: 'Users Directory',
            subtitle: 'View accounts and role assignments across Mentorio.',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppSearchBar(
            controller: _searchController,
            hintText: 'Search by name, email, or role...',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: filtered.isEmpty
                ? EmptyStateView(
                    icon: Icons.person_off_outlined,
                    title: 'No matching users',
                    message: 'Try clearing the search filter to view all users.',
                    actionLabel: 'Clear search',
                    onAction: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  )
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final user = filtered[index];
                      final roleTone = switch (user.roleLabel) {
                        'Admin' => AppStatusTone.warning,
                        'Mentor' => AppStatusTone.info,
                        _ => AppStatusTone.neutral,
                      };

                      return AppCard(
                        child: Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            AppAvatar(name: user.name, radius: 26),
                            ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 180),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    user.name,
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
                              label: user.isActive ? 'Active' : 'Pending',
                              tone: user.isActive
                                  ? AppStatusTone.success
                                  : AppStatusTone.warning,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
