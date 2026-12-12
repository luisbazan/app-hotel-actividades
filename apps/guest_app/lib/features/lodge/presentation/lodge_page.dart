import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';

/// "Lodge" — info del hotel + canal directo al equipo (spec 08).
/// SOS por SMS queda como placeholder de fase 2.
class LodgePage extends StatelessWidget {
  const LodgePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(VvSpacing.md),
        children: [
          Text(l10n.navLodge,
              style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: VvSpacing.sm),
          Text(l10n.lodgeInfo,
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: VvSpacing.lg),
          VvSectionLabel(l10n.contactTeam),
          const SizedBox(height: VvSpacing.sm),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.hiking_outlined),
                  title: Text(l10n.chatWithGuide),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/chat/guide'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.home_outlined),
                  title: Text(l10n.chatWithLodge),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/chat/lodge'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.call_outlined),
                  title: Text(l10n.call),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: VvSpacing.md),
          const Card(
            child: ListTile(
              leading: Icon(Icons.sos_outlined,
                  color: VvColors.error),
              title: Text('SOS'),
              subtitle: Text('SMS con GPS — fase 2'),
              enabled: false,
            ),
          ),
          const SizedBox(height: VvSpacing.lg),
          Center(
            child: TextButton.icon(
              icon: const Icon(Icons.logout,
                  size: 18, color: VvColors.textMuted),
              label: Text(l10n.signOut,
                  style: const TextStyle(color: VvColors.textMuted)),
              onPressed: () => _confirmSignOut(context),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.exitStayTitle),
        content: Text(l10n.exitStayWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.exitConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    // Cierra todo: sesión persistida, paquete local y auth — la app
    // vuelve a pedir el código de registro (RF-H2).
    await getIt<SignOutGuest>()();
    getIt<GuestSessionHolder>().session = null;
    if (context.mounted) context.go('/register');
  }
}
