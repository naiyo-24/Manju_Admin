import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../themes/app_theme.dart';

/// Converts a raw exception into a clean, user-friendly message without
/// exposing `Exception:` prefixes.
String formatErrorMessage(Object error, {String? fallback}) {
  final raw = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
  if (raw.isEmpty || raw == 'null') {
    return fallback ?? 'Something went wrong. Please try again.';
  }
  return raw;
}

/// Displays a floating error [SnackBar] without stacking duplicate snackbars.
void showErrorSnackBar(
  BuildContext context,
  Object error, {
  String? fallback,
}) {
  if (!context.mounted) return;
  final message = formatErrorMessage(error, fallback: fallback);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
}

/// Listens to an [AsyncValue] provider and shows an error [SnackBar] whenever
/// it transitions into an error state.
void listenForAsyncError<T>(
  BuildContext context,
  WidgetRef ref,
  ProviderListenable<AsyncValue<T>> provider, {
  String? fallback,
}) {
  ref.listen<AsyncValue<T>>(provider, (previous, next) {
    if (next.hasError && !(previous?.hasError ?? false)) {
      showErrorSnackBar(context, next.error!, fallback: fallback);
    }
  });
}

/// Clean fallback UI shown inside `AsyncValue.when(error: ...)` instead of
/// rendering raw exception strings directly on screen.
class ErrorFallbackView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const ErrorFallbackView({
    super.key,
    this.message = 'Unable to load data. Please try again.',
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 56,
              color: AppTheme.textSecondary.withValues(alpha: 0.45),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryGreen,
                  foregroundColor: Colors.white,
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
