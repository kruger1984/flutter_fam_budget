import 'package:family_budget/features/auth/providers/auth_provider.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:family_budget/shared/widgets/connection_error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opened by the router when the active family could not be loaded from the server.
class FamilyUnavailableScreen extends ConsumerWidget {
  const FamilyUnavailableScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: ConnectionErrorView(
        isLoading: ref.watch(familyProvider).isLoading,
        onRetry: () {
          // The profile was not loaded either, so the session is restored again.
          ref.invalidate(authProvider);
          ref.invalidate(familyProvider);
        },
      ),
    );
  }
}
