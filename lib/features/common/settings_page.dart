import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: PageBody(children: [
        if (me != null)
          AppCard(
            child: Row(children: [
              Avatar(me.name, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(me.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  Text(me.email, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                ]),
              ),
              Pill(me.role.name.toUpperCase()),
            ]),
          ),
        SectionTitle('Legal'),
        _tile(Icons.privacy_tip_rounded, 'Privacy Policy', () => context.push('/privacy')),
        _tile(Icons.description_rounded, 'Terms of Service', () => context.push('/terms')),
        _tile(Icons.info_rounded, 'About ${AppInfo.name}', () => context.push('/about')),
        SectionTitle('Account'),
        _tile(Icons.logout_rounded, 'Sign out', () async {
          final ok = await confirm(context, 'Sign out?', 'You can sign back in at any time.',
              ok: 'Sign out');
          if (ok) {
            await ref.read(authServiceProvider).signOut();
          }
        }),
        _tile(Icons.delete_forever_rounded, 'Delete account', () => _delete(context, ref),
            color: AppColors.danger),
      ]),
    );
  }

  Widget _tile(IconData icon, String label, VoidCallback onTap, {Color? color}) => AppCard(
        margin: const EdgeInsets.only(bottom: 10),
        onTap: onTap,
        child: Row(children: [
          Icon(icon, color: color ?? AppColors.lime),
          const SizedBox(width: 14),
          Expanded(
            child: Text(label,
                style: TextStyle(fontWeight: FontWeight.w600, color: color ?? AppColors.text)),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ]),
      );

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete account?'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
            'This permanently deletes your profile, tracking data and subscriptions. '
            'This cannot be undone. Enter your password to confirm.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: pass,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
          ),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              child: const Text('Delete')),
        ],
      ),
    );
    final password = pass.text;
    if (ok != true || password.isEmpty) return;
    try {
      await ref.read(authServiceProvider).deleteAccount(password);
      if (context.mounted) toast(context, 'Your account has been deleted.');
    } catch (e) {
      if (context.mounted) toast(context, friendlyError(e), error: true);
    }
  }
}

/// Account tab used by the admin role.
class AccountTab extends ConsumerWidget {
  const AccountTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const LoadingView();
    return PageBody(children: [
      const SizedBox(height: 8),
      const PageTitle('Account'),
      const SizedBox(height: 16),
      AppCard(
        padding: const EdgeInsets.all(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.lime.o(0.06), AppColors.card],
        ),
        borderColor: AppColors.lime.o(0.16),
        child: Row(children: [
          Avatar(me.name, size: 72),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(me.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h2),
              const SizedBox(height: 2),
              Text(me.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption),
              const SizedBox(height: 10),
              Pill(me.role.name.toUpperCase(), icon: Icons.admin_panel_settings_rounded),
            ]),
          ),
        ]),
      ),
      SectionTitle('Manage'),
      MenuTile(Icons.settings_rounded, 'Settings', 'Account and app options',
          () => context.push('/settings')),
      MenuTile(Icons.privacy_tip_rounded, 'Privacy Policy', 'How data is used',
          () => context.push('/privacy')),
      MenuTile(Icons.description_rounded, 'Terms of Service', 'The rules of using the app',
          () => context.push('/terms')),
      MenuTile(Icons.logout_rounded, 'Sign out', 'You can sign back in any time', () async {
        final ok = await confirm(context, 'Sign out?', 'You can sign back in at any time.',
            ok: 'Sign out');
        if (ok) await ref.read(authServiceProvider).signOut();
      }, color: AppColors.danger),
    ]);
  }
}
