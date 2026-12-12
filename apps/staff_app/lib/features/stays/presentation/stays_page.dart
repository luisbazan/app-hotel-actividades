import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../checkin/presentation/checkin_widgets.dart';
import 'stays_cubit.dart';

/// Inicio de recepción: llegadas del día (de la hoja de reservas) con
/// el estado de cada ficha; el histórico vive en `/history`.
class StaysPage extends StatelessWidget {
  const StaysPage({super.key, this.notice});

  /// Confirmación tras enviar una ficha («… quedó en la bandeja»).
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final staff = getIt<StaffSessionHolder>().user;
    return BlocProvider(
      create: (_) => StaysCubit(getIt(), staff?.hotelId ?? 'vira-vira')..load(),
      child: _StaysView(staff: staff, notice: notice),
    );
  }
}

class _StaysView extends StatefulWidget {
  const _StaysView({required this.staff, this.notice});

  final StaffUser? staff;
  final String? notice;

  @override
  State<_StaysView> createState() => _StaysViewState();
}

class _StaysViewState extends State<_StaysView> {
  @override
  void didUpdateWidget(covariant _StaysView old) {
    super.didUpdateWidget(old);
    // Volver al inicio tras enviar una ficha reutiliza esta pantalla.
    if (widget.notice != old.notice) context.read<StaysCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final staff = widget.staff;
    final firstName = (staff?.displayName ?? '').trim().split(' ').first;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                VvSpacing.sm,
                VvSpacing.sm,
                VvSpacing.lg,
                0,
              ),
              child: Row(
                children: [_MenuButton(), const Spacer(), const _OfflinePill()],
              ),
            ),
            Expanded(
              child: BlocBuilder<StaysCubit, StaysState>(
                builder: (context, state) => RefreshIndicator(
                  color: VvColors.primary,
                  onRefresh: context.read<StaysCubit>().pull,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      VvSpacing.lg,
                      VvSpacing.xs,
                      VvSpacing.lg,
                      VvSpacing.lg,
                    ),
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.wb_sunny_outlined,
                            size: 14,
                            color: VvColors.textMuted,
                          ),
                          const SizedBox(width: VvSpacing.xs),
                          Text(
                            '${_today(DateTime.now())} · '
                            '${_roleLabel(staff?.role)}',
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: VvSpacing.xs),
                      Text(
                        firstName.isEmpty ? 'Hola' : 'Hola, $firstName',
                        style: t.headlineSmall?.copyWith(fontSize: 28),
                      ),
                      if (widget.notice case final notice?) ...[
                        const SizedBox(height: VvSpacing.md),
                        _Notice(notice),
                      ],
                      const SizedBox(height: VvSpacing.lg),
                      Text(
                        'Llegadas de hoy',
                        style: t.titleLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: VvSpacing.md),
                      ...switch (state) {
                        StaysLoading() => [const VvSkeletonList(itemCount: 4)],
                        StaysFailure() => [
                          Text(
                            'No se pudieron cargar las llegadas.',
                            style: t.bodyMedium,
                          ),
                        ],
                        StaysLoaded(:final arrivals) => _sections(
                          context,
                          arrivals,
                        ),
                      },
                    ],
                  ),
                ),
              ),
            ),
            CheckInBottomBar(
              label: 'Escanear pasaporte',
              onPressed: () {
                final cubit = context.read<StaysCubit>();
                context.push('/checkin').then((_) => cubit.refresh());
              },
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(BuildContext context, List<Arrival> arrivals) {
    final cubit = context.read<StaysCubit>();
    return [
      if (arrivals.isEmpty)
        Text(
          'Sin llegadas para hoy.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      for (final a in arrivals)
        _ArrivalCard(
          title: arrivalTitle(a.reservation),
          subtitle:
              '${_guests(a.reservation.allGuests.length)} · ${_status(a)}',
          onTap: () =>
              (a.checkedIn
                      ? context.push('/stays/${a.stay!.stayId}')
                      : context.push('/checkin', extra: a.reservation))
                  .then((_) => cubit.refresh()),
        ),
      if (arrivals.any((a) => !a.checkedIn)) ...[
        const SizedBox(height: VvSpacing.sm),
        const CheckInNote(
          tone: NoteTone.info,
          text:
              'Al confirmar la reserva, eliges si la ficha va a la bandeja '
              'de guías o a un guía específico.',
        ),
      ],
    ];
  }
}

String _status(Arrival a) {
  if (!a.checkedIn) return 'Pendiente';
  final h = a.stay!.handoff;
  if (h == null) return 'Check-in listo';
  if (h.isDone) return 'Check-in completo';
  if (h.inInbox) return 'En la bandeja de guías';
  return 'Asignada a ${h.guideName ?? 'un guía'}';
}

/// Confirmación blanca con check verde (mockup R.2 / R.2b).
class _Notice extends StatelessWidget {
  const _Notice(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: VvSpacing.md,
      vertical: VvSpacing.sm + 2,
    ),
    decoration: BoxDecoration(
      color: VvColors.surface,
      borderRadius: BorderRadius.circular(VvRadii.field),
      border: Border.all(color: VvColors.border),
    ),
    child: Row(
      children: [
        const Icon(Icons.check, size: 18, color: VvColors.success),
        const SizedBox(width: VvSpacing.sm),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    ),
  );
}

const _weekdays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const _monthsShort = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

String _today(DateTime d) =>
    '${_weekdays[d.weekday - 1]} ${d.day} ${_monthsShort[d.month - 1]}';

String _roleLabel(StaffRole? r) => switch (r) {
  StaffRole.reception => 'Recepción',
  StaffRole.coordinator => 'Coordinación',
  StaffRole.guide => 'Guía',
  StaffRole.admin => 'Administración',
  null => '',
};

String _guests(int n) => n == 1 ? '1 huésped' : '$n huéspedes';

/// «Familia Miller · Hab. 12» para grupos (primer apellido del titular
/// según la hoja); el nombre si viene solo. Compartido con el envío al guía.
String arrivalTitle(Stay stay, {bool withRoom = true}) {
  final holder = stay.guest;
  final fromSheet = holder.surname?.trim() ?? '';
  final surname = fromSheet.isNotEmpty
      ? fromSheet.split(RegExp(r'\s+')).first
      : holder.fullName.trim().split(' ').last;
  final who = stay.allGuests.length > 1 && surname.isNotEmpty
      ? 'Familia $surname'
      : stay.guestNames;
  final room = stay.roomNumber;
  return !withRoom || room == null || room.isEmpty ? who : '$who · Hab. $room';
}

class _MenuButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
    icon: const Icon(Icons.menu, color: VvColors.textMuted),
    tooltip: 'Menú',
    onSelected: (v) async {
      if (v == 'catalog') {
        await context.push('/catalog');
      } else if (v == 'history') {
        await context.push('/history');
      } else if (v == 'logout') {
        await getIt<SignInStaff>().signOut();
        getIt<StaffSessionHolder>().user = null;
        if (context.mounted) context.go('/login');
      }
    },
    itemBuilder: (_) => [
      const PopupMenuItem(value: 'history', child: Text('Histórico')),
      if (getIt<StaffSessionHolder>().user?.can(
            StaffPermission.manageCatalog,
          ) ??
          false)
        const PopupMenuItem(
          value: 'catalog',
          child: Text('Actividades y guías'),
        ),
      const PopupMenuItem(value: 'logout', child: Text('Cerrar sesión')),
    ],
  );
}

/// Los datos de recepción quedan en el teléfono (caché offline).
class _OfflinePill extends StatelessWidget {
  const _OfflinePill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: VvSpacing.sm + 2,
      vertical: VvSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: VvColors.surfaceMuted,
      borderRadius: BorderRadius.circular(VvRadii.chip),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.download_outlined,
          size: 14,
          color: VvColors.textMuted,
        ),
        const SizedBox(width: VvSpacing.xs),
        Text(
          'Guardado sin señal',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class _ArrivalCard extends StatelessWidget {
  const _ArrivalCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: VvSpacing.sm),
      child: Material(
        color: VvColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VvRadii.field),
          side: const BorderSide(color: VvColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VvSpacing.md,
              vertical: VvSpacing.md - 2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.titleMedium?.copyWith(fontSize: 15)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: t.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: VvColors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
