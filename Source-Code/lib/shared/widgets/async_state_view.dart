import 'package:flutter/material.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';

/// Standardizes loading, error, empty, and loaded states across screens.
class AsyncStateView<T> extends StatelessWidget {
  const AsyncStateView({
    required this.isLoading,
    required this.data,
    required this.builder,
    this.errorMessage,
    this.isEmpty = false,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage = 'Items will appear here once available.',
    this.emptyIcon = Icons.inbox_outlined,
    this.onRetry,
    super.key,
  });

  final bool isLoading;
  final T? data;
  final Widget Function(BuildContext context, T data) builder;
  final String? errorMessage;
  final bool isEmpty;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading && data == null) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (errorMessage != null && data == null) {
      return EmptyStateView(
        icon: Icons.error_outline_rounded,
        title: 'Unable to load content',
        message: errorMessage!,
        actionLabel: onRetry != null ? 'Try again' : null,
        onAction: onRetry,
      );
    }

    if (data == null || isEmpty) {
      return EmptyStateView(
        icon: emptyIcon,
        title: emptyTitle,
        message: emptyMessage,
        actionLabel: onRetry != null ? 'Refresh' : null,
        onAction: onRetry,
      );
    }

    return builder(context, data as T);
  }
}
