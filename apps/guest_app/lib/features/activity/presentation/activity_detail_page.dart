import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';

/// Detalle de actividad + vista de trek activo (spec 08 · P2/P6).
/// Recibe la [ScheduledActivity] completa por `extra` (viene del stream
/// del itinerario, así refleja cambios de última hora).
class ActivityDetailPage extends StatelessWidget {
  const ActivityDetailPage({super.key, required this.scheduled});

  final ScheduledActivity scheduled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final a = scheduled.activity;
    final fmt = DateFormat.Hm();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.activityDetails)),
      body: ListView(
        padding: const EdgeInsets.all(VvSpacing.md),
        children: [
          Text(a.name.of(lang),
              style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: VvSpacing.sm),
          Text(a.description.of(lang),
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: VvSpacing.md),
          Wrap(
            spacing: VvSpacing.sm,
            runSpacing: VvSpacing.sm,
            children: [
              _InfoChip(Icons.schedule,
                  l10n.minutesValue(a.durationMinutes)),
              if (a.distanceKm != null)
                _InfoChip(Icons.straighten, l10n.kmValue(a.distanceKm!)),
              _InfoChip(Icons.place_outlined, scheduled.meetingPoint),
              _InfoChip(Icons.flag_outlined,
                  _statusLabel(l10n, scheduled.status)),
            ],
          ),
          if (scheduled.changeNotice != null) ...[
            const SizedBox(height: VvSpacing.md),
            VvNoticeBadge(
                text: scheduled.changeNotice!.message.of(lang)),
          ],
          if (scheduled.guide != null) ...[
            const SizedBox(height: VvSpacing.lg),
            VvSectionLabel(l10n.yourGuide),
            const SizedBox(height: VvSpacing.sm),
            _GuideCard(guide: scheduled.guide!),
          ],
          if (scheduled.stages.isNotEmpty) ...[
            const SizedBox(height: VvSpacing.lg),
            VvSectionLabel(l10n.stagesTitle),
            const SizedBox(height: VvSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(VvSpacing.md),
                child: Column(
                  children: [
                    for (var i = 0; i < scheduled.stages.length; i++)
                      VvStageRow(
                        order: scheduled.stages[i].order,
                        name: scheduled.stages[i].name.of(lang),
                        subtitle: scheduled.stages[i].description,
                        time: scheduled.stages[i].scheduledTime == null
                            ? null
                            : fmt.format(
                                scheduled.stages[i].scheduledTime!),
                        isFirst: i == 0,
                        isLast: i == scheduled.stages.length - 1,
                        done: scheduled.stages[i].order <
                            scheduled.currentStageIndex,
                      ),
                  ],
                ),
              ),
            ),
          ],
          if (a.whatToBring.isNotEmpty) ...[
            const SizedBox(height: VvSpacing.lg),
            VvSectionLabel(l10n.bringList),
            const SizedBox(height: VvSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(VvSpacing.md),
                child: Column(
                  children: [
                    for (final item in a.whatToBring)
                      VvChecklistItem(label: item.of(lang), checked: false),
                  ],
                ),
              ),
            ),
          ],
          if (a.trail != null && a.trail!.points.isNotEmpty) ...[
            const SizedBox(height: VvSpacing.lg),
            OutlinedButton.icon(
              onPressed: () =>
                  context.push('/activity/trail', extra: scheduled),
              icon: const Icon(Icons.route_outlined),
              label: Text(l10n.viewTrail),
            ),
          ],
          const SizedBox(height: VvSpacing.xl),
          if (scheduled.status == ScheduledActivityStatus.done)
            FilledButton.icon(
              onPressed: () => context.push('/feedback/${scheduled.id}'),
              icon: const Icon(Icons.sentiment_satisfied_outlined),
              label: Text(l10n.rateExperience),
            )
          else
            FilledButton.icon(
              onPressed: () => context.push('/scan'),
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(l10n.scanCheckpoint),
            ),
        ],
      ),
    );
  }

  static String _statusLabel(
      AppLocalizations l10n, ScheduledActivityStatus s) =>
      switch (s) {
        ScheduledActivityStatus.done => l10n.statusDone,
        ScheduledActivityStatus.inProgress => l10n.statusInProgress,
        ScheduledActivityStatus.cancelled => l10n.statusCancelled,
        _ => '',
      };
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.icon, this.label);

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
        avatar: Icon(icon, size: 16, color: VvColors.textMuted),
        label: Text(label),
        backgroundColor: VvColors.surfaceMuted,
        side: BorderSide.none,
      );
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({required this.guide});

  final Guide guide;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: VvColors.primary,
            child: Text(guide.displayName.characters.first,
                style: const TextStyle(color: VvColors.onPrimary)),
          ),
          title: Text(guide.displayName,
              style: Theme.of(context).textTheme.titleMedium),
          subtitle: Text([
            if (guide.specialty.isNotEmpty) guide.specialty,
            if (guide.yearsExperience != null)
              '${guide.yearsExperience} años',
            guide.languages.join(' · ').toUpperCase(),
          ].where((s) => s.isNotEmpty).join(' · ')),
          trailing: IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => context.push('/chat/guide'),
          ),
        ),
      );
}
