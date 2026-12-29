import 'package:family_budget/features/auth/providers/auth_provider.dart';
import 'package:family_budget/features/family/providers/family_pod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  Future<void> _changeFamily(BuildContext context, WidgetRef ref, String familyName) async {
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Змінити сім\'ю?'),
        content: Text('Відкриється вибір сім\'ї. Дані сім\'ї «$familyName» збережуться, і ти зможеш повернутися до неї.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Скасувати')),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Змінити')),
        ],
      ),
    );
    if (isConfirmed != true || !context.mounted) return;

    final notifier = ref.read(familyProvider.notifier);
    Navigator.pop(context);
    context.go('/gate');
    notifier.clearActiveFamily();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final user = ref.watch(currentUserProvider);
    final family = ref.watch(familyProvider).value;

    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(user?.name ?? 'Користувач', style: TextStyle(color: colors.onPrimaryContainer)),
            accountEmail: Text(user?.email ?? '', style: TextStyle(color: colors.onPrimaryContainer)),
            currentAccountPicture: CircleAvatar(
              backgroundColor: colors.primary,
              child: Text(user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : '?', style: TextStyle(fontSize: 24, color: colors.onPrimary)),
            ),
            decoration: BoxDecoration(color: colors.primaryContainer),
          ),

          ListTile(
            leading: const Icon(Icons.family_restroom),
            title: Text('Сім\'я: ${family?.name ?? 'Не вибрано'}'),
            subtitle: Text(family == null ? 'Змінити сім\'ю' : '${family.role.label} · змінити сім\'ю'),
            trailing: const Icon(Icons.swap_horiz),
            onTap: () => _changeFamily(context, ref, family?.name ?? ''),
          ),
          const Divider(),

          ListTile(
            leading: const Icon(Icons.account_balance_wallet),
            title: const Text('Управління рахунками'),
            onTap: () {
              Navigator.pop(context);
              context.push('/manage-accounts');
            },
          ),
          ListTile(
            leading: const Icon(Icons.category),
            title: const Text('Категорії транзакцій'),
            onTap: () {
              Navigator.pop(context);
              context.push('/manage-categories');
            },
          ),
          const Divider(),

          ListTile(
            leading: Icon(Icons.exit_to_app, color: colors.error),
            title: Text('Вийти', style: TextStyle(color: colors.error)),
            onTap: () async {
              showDialog<void>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const PopScope(canPop: false, child: Center(child: CircularProgressIndicator())),
              );
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
            },
          ),
        ],
      ),
    );
  }
}
