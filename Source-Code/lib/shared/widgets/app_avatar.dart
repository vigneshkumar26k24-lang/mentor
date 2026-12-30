import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Displays a user or mentor photo (from local bytes or network URL) and falls
/// back gracefully to high-contrast initials in a circular badge.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    required this.name,
    this.photoUrl,
    this.imageBytes,
    this.radius = 22,
    this.backgroundColor,
    this.foregroundColor,
    super.key,
  });

  final String name;
  final String? photoUrl;
  final Uint8List? imageBytes;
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
    final diameter = radius * 2;

    Widget buildFallback() {
      return Center(
        child: Text(
          _initials,
          style: TextStyle(
            color: fg,
            fontSize: radius * 0.68,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
    }

    if (imageBytes != null && imageBytes!.isNotEmpty) {
      return ClipOval(
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: ColoredBox(
            color: bg,
            child: Image.memory(
              imageBytes!,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => buildFallback(),
            ),
          ),
        ),
      );
    }

    final trimmedUrl = photoUrl?.trim() ?? '';
    if (trimmedUrl.isNotEmpty) {
      return ClipOval(
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: ColoredBox(
            color: bg,
            child: Image.network(
              trimmedUrl,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => buildFallback(),
            ),
          ),
        ),
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: bg,
      foregroundColor: fg,
      child: buildFallback(),
    );
  }
}
