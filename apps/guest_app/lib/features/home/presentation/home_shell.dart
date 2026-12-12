import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';

/// Shell con bottom nav: Hoy · Mi estadía · Impacto · Lodge (spec 08).
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final location = GoRouterState.of(context).uri.path;
    final index = switch (location) {
      '/stay' => 1,
      '/impact' => 2,
      '/lodge' => 3,
      _ => 0,
    };
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context
            .go(const ['/today', '/stay', '/impact', '/lodge'][i]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.wb_sunny_outlined),
            label: l10n.navToday,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_today_outlined),
            label: l10n.navStay,
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_outline),
            label: l10n.navImpact,
          ),
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: l10n.navLodge,
          ),
        ],
      ),
    );
  }
}

/// P1 — Home "Hoy": saludo, próxima actividad, accesos, más tarde.
/// Versión scaffold: consume itinerario del puerto fake vía stream.
class TodayPage extends StatelessWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final session = getIt<GuestSessionHolder>().session;
    final itinerary = getIt<WatchItinerary>();

    return SafeArea(
      child: StreamBuilder<Result<List<ScheduledActivity>>>(
        stream: itinerary(
          session?.stayId ?? '',
          guestId: session?.guestId ?? '',
        ),
        builder: (context, snapshot) {
          final activities = snapshot.data?.valueOrNull ?? [];
          final next = activities.isNotEmpty ? activities.first : null;
          final later = activities.length > 1 ? activities.last : null;
          // Sin datos aún y stream esperando → skeleton, no pantalla vacía.
          final loading = !snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting;
          return ListView(
            padding: const EdgeInsets.all(VvSpacing.md),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('6BEYOND',
                      style: Theme.of(context).textTheme.labelSmall),
                  OfflineBadge(label: l10n.savedOffline),
                ],
              ),
              const SizedBox(height: VvSpacing.md),
              Text(
                l10n.goodMorning(session?.guestName ?? 'Sarah'),
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: VvSpacing.lg),
              if (loading) const VvSkeletonList(),
              if (next != null) _NextActivityCard(activity: next, lang: lang),
              const SizedBox(height: VvSpacing.md),
              Row(
                children: [
                  _QuickAction(
                      icon: Icons.map_outlined, label: l10n.mapOffline),
                  _QuickAction(icon: Icons.call_outlined, label: l10n.call),
                  _QuickAction(
                      icon: Icons.help_outline, label: l10n.help),
                ],
              ),
              if (later != null) ...[
                const SizedBox(height: VvSpacing.lg),
                VvSectionLabel(l10n.laterToday),
                const SizedBox(height: VvSpacing.sm),
                Card(
                  child: ListTile(
                    title: Text(later.activity.name.of(lang)),
                    subtitle: Text(
                        '${_hhmm(later.scheduledStart)} · ${later.meetingPoint}'),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _NextActivityCard extends StatefulWidget {
  const _NextActivityCard({required this.activity, required this.lang});

  final ScheduledActivity activity;
  final String lang;

  @override
  State<_NextActivityCard> createState() => _NextActivityCardState();
}

class _NextActivityCardState extends State<_NextActivityCard> {
  late final List<bool> _checked = List.filled(
      widget.activity.activity.whatToBring.length, false);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final a = widget.activity;
    final done = _checked.where((c) => c).length;
    final total = _checked.length;

    return Container(
      padding: const EdgeInsets.all(VvSpacing.md),
      decoration: BoxDecoration(
        color: VvColors.primary,
        borderRadius: BorderRadius.circular(VvRadii.cardLarge),
      ),
      child: DefaultTextStyle(
        style: Theme.of(context)
            .textTheme
            .bodyMedium!
            .copyWith(color: VvColors.onPrimary),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            VvSectionLabel(
              l10n.nextUpIn('1 h 20 min'),
              color: VvColors.onPrimary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: VvSpacing.xs),
            Text(a.activity.name.of(widget.lang),
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(color: VvColors.onPrimary)),
            Text(
                '${TodayPage._hhmm(a.scheduledStart)} · ${a.meetingPoint}'),
            if (a.changeNotice != null) ...[
              const SizedBox(height: VvSpacing.sm),
              VvNoticeBadge(
                  text: a.changeNotice!.message.of(widget.lang)),
            ],
            const SizedBox(height: VvSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                VvSectionLabel(l10n.bringList,
                    color: VvColors.onPrimary.withValues(alpha: 0.7)),
                Text(l10n.itemsReady(done, total),
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            for (var i = 0; i < total; i++)
              VvChecklistItem(
                label: a.activity.whatToBring[i].of(widget.lang),
                checked: _checked[i],
                dark: true,
                onChanged: (v) => setState(() => _checked[i] = v),
              ),
            if (a.guide != null)
              Text('${a.guide!.displayName} · Guía'),
            const SizedBox(height: VvSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                onPressed: () =>
                    context.push('/activity', extra: a),
                child: Text(l10n.details),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: VvSpacing.md),
            child: Column(
              children: [
                Icon(icon, size: 20),
                const SizedBox(height: VvSpacing.xs),
                Text(label,
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      );
}

/// Páginas placeholder de las otras pestañas (M5 las implementa).
class PlaceholderTab extends StatelessWidget {
  const PlaceholderTab({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Center(
        child: Text('$title — ${l10n.comingSoon}',
            style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}
