import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';

/// Histórico: todas las estadías registradas del hotel, con búsqueda
/// por habitación, huésped o reserva (fuera del inicio diario).
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<Result<List<StaySummary>>> _future = _load();
  String _query = '';

  Future<Result<List<StaySummary>>> _load() => getIt<SearchStays>()(
    StayQuery(
      hotelId: getIt<StaffSessionHolder>().user?.hotelId ?? 'vira-vira',
      activeOnly: false,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Histórico')),
    body: FutureBuilder(
      future: _future,
      builder: (context, snap) {
        final result = snap.data;
        if (result == null) {
          return const Padding(
            padding: EdgeInsets.all(VvSpacing.lg),
            child: VvSkeletonList(itemCount: 4),
          );
        }
        final stays = filterStaysByRoomOrGuest(
          result.valueOrNull ?? const [],
          _query,
        );
        return RefreshIndicator(
          onRefresh: () async {
            final f = _load();
            setState(() => _future = f);
            await f;
          },
          child: ListView(
            padding: const EdgeInsets.all(VvSpacing.lg),
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Habitación, huésped o reserva',
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: VvSpacing.md),
              if (result is Err)
                const Text('No se pudo cargar el histórico.')
              else if (stays.isEmpty)
                const Text('Sin estadías registradas.'),
              for (final s in stays)
                _RoomCard(s, onTap: () => context.push('/stays/${s.stayId}')),
            ],
          ),
        );
      },
    ),
  );
}

/// Vínculo de la app del huésped — estado independiente del
/// check-in hotelero: puede vincular antes de llegar o jamás hacerlo.
class _AppChip extends StatelessWidget {
  const _AppChip(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    final linked = count > 0;
    final color = linked ? VvColors.success : VvColors.accent;
    final label = linked
        ? 'App ✓${count > 1 ? ' ×$count' : ''}'
        : 'App pendiente';
    return Tooltip(
      message: linked
          ? 'El huésped ya canjeó su código '
                '($count dispositivo${count == 1 ? '' : 's'})'
          : 'Aún no canjea su código de registro',
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: VvSpacing.sm,
          vertical: VvSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(VvRadii.chip),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.status);

  final StayStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      StayStatus.checkedIn => ('En casa', VvColors.success),
      StayStatus.checkedOut => ('Checkout', VvColors.textMuted),
      _ => ('Reserva', VvColors.accent),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: VvSpacing.sm,
        vertical: VvSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(VvRadii.chip),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color),
      ),
    );
  }
}

/// Tarjeta centrada en la habitación: número, huéspedes y reserva.
class _RoomCard extends StatelessWidget {
  const _RoomCard(this.s, {required this.onTap});

  final StaySummary s;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final guests = s.guestCount == 1
        ? '1 huésped'
        : '${s.guestCount} huéspedes';
    return Card(
      margin: const EdgeInsets.only(bottom: VvSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(VvSpacing.md),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'HAB.',
                      style: t.labelSmall?.copyWith(
                        color: c.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      s.roomNumber ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: c.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: VvSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.guestName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleMedium,
                    ),
                    const SizedBox(height: VvSpacing.xs),
                    Text('$guests · ${s.reservationCode}', style: t.bodySmall),
                    const SizedBox(height: VvSpacing.sm),
                    Wrap(
                      spacing: VvSpacing.xs,
                      runSpacing: VvSpacing.xs,
                      children: [
                        _StatusChip(s.status),
                        _AppChip(s.linkedGuestCount),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
