import 'package:flutter/material.dart';

/// Shown instead of content when the server cannot be reached.
class ConnectionErrorView extends StatelessWidget {
  const ConnectionErrorView({super.key, required this.onRetry, this.isLoading = false});

  final VoidCallback onRetry;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 64),
            const SizedBox(height: 16),
            Text('Немає з\'єднання із сервером', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text('Перевір інтернет і спробуй ще раз', textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: isLoading ? null : onRetry,
              child: isLoading
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Повторити'),
            ),
          ],
        ),
      ),
    );
  }
}
