import 'package:flutter/material.dart';

/// Displays user or mentor initials in a consistent circular badge.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    required this.name,
    this.radius = 22,
    this.backgroundColor,
    this.foregroundColor,
    super.key,
  });

  final String name;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;

  String get _initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bg = backgroundColor ?? colorScheme.primary.withAlpha(30);
    final fg = foregroundColor ?? colorScheme.primary;

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      foregroundColor: fg,
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: radius * 0.68,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
