import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';

/// "Mi estadía" — itinerario completo agrupado por día (spec 08).
class StayPage extends StatelessWidget {
  const StayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    final session = getIt<GuestSessionHolder>().session;
    final stayId = session?.stayId ?? '';
    final dayFmt = DateFormat('EEEE d MMMM', lang);
    final timeFmt = DateFormat.Hm();

    return SafeArea(
      child: StreamBuilder<Result<List<ScheduledActivity>>>(
        stream: getIt<WatchItinerary>()(
          stayId,
          guestId: session?.guestId ?? '',
        ),
        builder: (context, snapshot) {
          final items = snapshot.data?.valueOrNull ?? [];
          final loading = !snapshot.hasData &&
              snapshot.connectionState == ConnectionState.waiting;
          return ListView(
            padding: const EdgeInsets.all(VvSpacing.md),
            children: [
              Text(l10n.fullItinerary,
                  style: Theme.of(context).textTheme.displayMedium),
              const SizedBox(height: VvSpacing.lg),
              if (loading)
                const VvSkeletonList(itemCount: 3)
              else if (items.isEmpty)
                Text(l10n.noActivities,
                    style: Theme.of(context).textTheme.bodyMedium)
              else
                ..._groupByDay(items, dayFmt, timeFmt, lang),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _groupByDay(
    List<ScheduledActivity> items,
    DateFormat dayFmt,
    DateFormat timeFmt,
    String lang,
  ) {
    final byDay = <DateTime, List<ScheduledActivity>>{};
    for (final a in items) {
      final d = a.scheduledStart;
      final key = DateTime(d.year, d.month, d.day);
      byDay.putIfAbsent(key, () => []).add(a);
    }
    final days = byDay.keys.toList()..sort();
    return [
      for (final day in days) ...[
        VvSectionLabel(dayFmt.format(day)),
        const SizedBox(height: VvSpacing.sm),
        for (final a in byDay[day]!)
          _ActivityCard(scheduled: a, timeFmt: timeFmt, lang: lang),
        const SizedBox(height: VvSpacing.md),
      ],
    ];
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({
    required this.scheduled,
    required this.timeFmt,
    required this.lang,
  });

  final ScheduledActivity scheduled;
  final DateFormat timeFmt;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final inProgress =
        scheduled.status == ScheduledActivityStatus.inProgress;
    return Card(
      child: ListTile(
        onTap: () =>
            context.push('/activity', extra: scheduled),
        leading: Container(
          width: 48,
          decoration: BoxDecoration(
            color: inProgress ? VvColors.primary : VvColors.surfaceMuted,
            borderRadius: BorderRadius.circular(VvRadii.field),
          ),
          alignment: Alignment.center,
          child: Text(
            timeFmt.format(scheduled.scheduledStart),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color:
                      inProgress ? VvColors.onPrimary : VvColors.text,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        title: Text(scheduled.activity.name.of(lang)),
        subtitle: Text(scheduled.meetingPoint),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
