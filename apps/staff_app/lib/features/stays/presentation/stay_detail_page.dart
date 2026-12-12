import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../checkin/presentation/guide_handoff_sheet.dart';
import 'stays_page.dart' show arrivalTitle;
import 'registration_qr_page.dart';
import 'stay_detail_cubit.dart';

/// Ficha de estadía en recepción (RF-S2/S3/S4): datos del huésped,
/// captura de perfil, check-in y generación del QR de registro.
class StayDetailPage extends StatelessWidget {
  const StayDetailPage({super.key, required this.stayId});

  final String stayId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => StayDetailCubit(
            getIt(), getIt(), getIt(), getIt(), getIt(), stayId)
          ..load(),
        child: const _StayDetailView(),
      );
}

class _StayDetailView extends StatefulWidget {
  const _StayDetailView();

  @override
  State<_StayDetailView> createState() => _StayDetailViewState();
}

class _StayDetailViewState extends State<_StayDetailView> {
  final _allergies = TextEditingController();
  final _foodRestrictions = TextEditingController();
  final _preferences = TextEditingController();
  final _ecName = TextEditingController();
  final _ecPhone = TextEditingController();
  final _ecRelation = TextEditingController();
  final _conditions = TextEditingController();
  final _medical = TextEditingController();
  final _notes = TextEditingController();
  bool _hydrated = false;

  @override
  void dispose() {
    for (final c in [
      _allergies,
      _foodRestrictions,
      _preferences,
      _ecName,
      _ecPhone,
      _ecRelation,
      _conditions,
      _medical,
      _notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _hydrate(GuestProfile p) {
    if (_hydrated) return;
    _hydrated = true;
    _allergies.text = p.allergies.join(', ');
    _foodRestrictions.text = p.foodRestrictions.join(', ');
    _preferences.text = p.preferences.join(', ');
    _ecName.text = p.emergencyContact?.name ?? '';
    _ecPhone.text = p.emergencyContact?.phone ?? '';
    _ecRelation.text = p.emergencyContact?.relationship ?? '';
    _conditions.text = p.medicalConditions.join(', ');
    _medical.text = p.medicalNotes;
    _notes.text = p.notes;
  }

  List<String> _csv(TextEditingController c) => c.text
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<StayDetailCubit, StayDetailState>(
      listener: (context, state) {
        if (state is StayDetailReady) {
          if (state.notice != null) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.notice!)));
          }
          final token = state.token;
          if (token != null) {
            context.push('/stays/${state.stay.id}/qr',
                extra: GuestQrArgs(state.stay));
          }
        }
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Ficha del huésped')),
        body: switch (state) {
          StayDetailLoading() => ListView(
              padding: const EdgeInsets.all(VvSpacing.md),
              children: const [VvSkeletonList(itemCount: 3)],
            ),
          StayDetailFailure() => Center(
              child: Text('No se pudo cargar la estadía.',
                  style: Theme.of(context).textTheme.bodyMedium)),
          StayDetailReady(:final stay, :final saving) => () {
              _hydrate(stay.profile);
              return _form(context, stay, saving);
            }(),
        },
      ),
    );
  }

  Widget _form(BuildContext context, Stay stay, bool saving) {
    final cubit = context.read<StayDetailCubit>();
    final checkedIn = stay.status == StayStatus.checkedIn;
    return ListView(
      padding: const EdgeInsets.all(VvSpacing.md),
      children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(
                child: Text(stay.guest.fullName.isEmpty
                    ? '?'
                    : stay.guest.fullName[0])),
            title: Text(stay.guest.fullName),
            subtitle: Text(
                '${stay.reservationCode}${stay.roomNumber == null ? '' : ' · Hab. ${stay.roomNumber}'}\n'
                '${_fmt(stay.checkIn)} → ${_fmt(stay.checkOut)}'),
            isThreeLine: true,
            trailing: checkedIn
                ? const Icon(Icons.check_circle,
                    color: VvColors.success)
                : null,
          ),
        ),
        const SizedBox(height: VvSpacing.sm),
        // Estado del vínculo con la guest app — cuántos dispositivos
        // del grupo canjearon el QR de registro.
        Row(children: [
          Icon(
            stay.linkedGuestCount > 0
                ? Icons.smartphone
                : Icons.smartphone_outlined,
            size: 18,
            color: stay.linkedGuestCount > 0
                ? VvColors.success
                : VvColors.textMuted,
          ),
          const SizedBox(width: VvSpacing.sm),
          Expanded(
            child: Text(
              stay.linkedGuestCount > 0
                  ? 'App vinculada — '
                      '${stay.linkedGuestCount} dispositivo'
                      '${stay.linkedGuestCount == 1 ? '' : 's'}'
                      '${stay.linkedGuestIds.isEmpty ? '' : ' (${[
                          for (final g in stay.allGuests)
                            if (stay.isLinked(g.id)) g.firstName,
                        ].join(', ')})'}'
                  : 'App sin vincular — pídele que escanee el QR',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: stay.linkedGuestCount > 0
                      ? VvColors.success
                      : VvColors.textMuted),
            ),
          ),
        ]),
        const SizedBox(height: VvSpacing.lg),
        const VvSectionLabel('Perfil del huésped'),
        const SizedBox(height: VvSpacing.sm),
        _Field(controller: _allergies, label: 'Alergias (separadas por coma)', icon: Icons.warning_amber_outlined),
        _Field(controller: _foodRestrictions, label: 'Restricciones alimentarias', icon: Icons.restaurant_outlined),
        _Field(controller: _preferences, label: 'Preferencias y gustos', icon: Icons.favorite_outline),
        const SizedBox(height: VvSpacing.sm),
        const VvSectionLabel('Contacto de emergencia'),
        const SizedBox(height: VvSpacing.sm),
        _Field(controller: _ecName, label: 'Nombre', icon: Icons.person_outline),
        _Field(controller: _ecPhone, label: 'Teléfono', icon: Icons.call_outlined),
        _Field(controller: _ecRelation, label: 'Relación', icon: Icons.family_restroom_outlined),
        const SizedBox(height: VvSpacing.sm),
        const VvSectionLabel('Salud — clave para treks (confidencial)'),
        const SizedBox(height: VvSpacing.sm),
        _Field(controller: _conditions, label: 'Condiciones médicas (asma, cardiopatía, diabetes…)', icon: Icons.monitor_heart_outlined),
        _Field(controller: _medical, label: 'Notas médicas', icon: Icons.medical_information_outlined, maxLines: 2),
        _Field(controller: _notes, label: 'Notas generales', icon: Icons.notes_outlined, maxLines: 2),
        const SizedBox(height: VvSpacing.lg),
        OutlinedButton.icon(
          icon: const Icon(Icons.save_outlined),
          label: const Text('Guardar perfil'),
          onPressed: saving ? null : () => cubit.saveProfile(
                GuestProfile(
                  allergies: _csv(_allergies),
                  foodRestrictions: _csv(_foodRestrictions),
                  preferences: _csv(_preferences),
                  emergencyContact: _ecName.text.trim().isEmpty
                      ? null
                      : EmergencyContact(
                          name: _ecName.text.trim(),
                          phone: _ecPhone.text.trim(),
                          relationship: _ecRelation.text.trim(),
                        ),
                  medicalConditions: _csv(_conditions),
                  medicalNotes: _medical.text.trim(),
                  notes: _notes.text.trim(),
                  physicalRestrictions: stay.profile.physicalRestrictions,
                  medicalRestrictions: stay.profile.medicalRestrictions,
                  foodRestrictionsOther: stay.profile.foodRestrictionsOther,
                  fitnessLevel: stay.profile.fitnessLevel,
                  outdoorExperience: stay.profile.outdoorExperience,
                  interests: stay.profile.interests,
                ),
              ),
        ),
        const SizedBox(height: VvSpacing.sm),
        if (checkedIn &&
            stay.handoff == null &&
            _can(StaffPermission.sendToGuide)) ...[
          FilledButton.icon(
            icon: const Icon(Icons.send_outlined),
            label: const Text('Enviar al guía'),
            onPressed: saving ? null : () => _sendToGuide(context, stay),
          ),
          const SizedBox(height: VvSpacing.sm),
        ],
        if (!checkedIn)
          FilledButton.icon(
            icon: const Icon(Icons.login),
            label: const Text('Hacer check-in'),
            onPressed: saving ? null : cubit.checkIn,
          )
        else if (!stay.waiverSigned)
          FilledButton.icon(
            icon: const Icon(Icons.checklist_outlined),
            label: const Text('Continuar Activity Planning'),
            onPressed: saving
                ? null
                : () => context.push('/stays/${stay.id}/planning'),
          )
        else
          FilledButton.icon(
            icon: const Icon(Icons.qr_code_2),
            label: const Text('QR por huésped'),
            onPressed: saving
                ? null
                : () => context.push('/stays/${stay.id}/qr',
                    extra: GuestQrArgs(stay)),
          ),
        const SizedBox(height: VvSpacing.lg),
        _ItinerarySection(stayId: stay.id),
        const SizedBox(height: VvSpacing.sm),
        if (_can(StaffPermission.scheduleActivities))
          OutlinedButton.icon(
            icon: const Icon(Icons.event_available_outlined),
            label: const Text('Asignar actividad'),
            onPressed: () => context.push('/stays/${stay.id}/assign'),
          ),
        if (saving) ...[
          const SizedBox(height: VvSpacing.md),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }

  bool _can(StaffPermission p) =>
      getIt<StaffSessionHolder>().user?.can(p) ?? false;

  Future<void> _sendToGuide(BuildContext context, Stay stay) async {
    final choice = await showGuideHandoffSheet(
      context,
      subtitle: arrivalTitle(stay),
    );
    if (choice == null || !context.mounted) return;
    final r = await getIt<SendToGuide>()(
      stay.id,
      guide: choice.guide,
      sentBy: getIt<StaffSessionHolder>().user?.uid ?? '',
    );
    if (!context.mounted) return;
    switch (r) {
      case Ok():
        context.go(
          '/stays',
          extra: handoffNotice(
            arrivalTitle(stay, withRoom: false),
            choice.guide,
          ),
        );
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo enviar (${failure.runtimeType})')),
        );
    }
  }

  static String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

/// Itinerario de la estadía tal como lo ve el huésped (stream
/// local-first — el mismo puerto que usa la app del huésped).
class _ItinerarySection extends StatelessWidget {
  const _ItinerarySection({required this.stayId});

  final String stayId;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Result<List<ScheduledActivity>>>(
      stream: getIt<ItineraryRepository>().watchItinerary(stayId),
      builder: (context, snap) {
        final activities = snap.data?.valueOrNull ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const VvSectionLabel('Actividades programadas'),
            const SizedBox(height: VvSpacing.sm),
            if (snap.connectionState == ConnectionState.waiting)
              const VvSkeletonList(itemCount: 1)
            else if (activities.isEmpty)
              Text('Sin actividades asignadas.',
                  style: Theme.of(context).textTheme.bodySmall)
            else
              for (final a in activities)
                Card(
                  margin:
                      const EdgeInsets.only(bottom: VvSpacing.sm),
                  child: ListTile(
                    dense: true,
                    leading: const Icon(Icons.hiking,
                        color: VvColors.accent),
                    title: Text(a.activity.name.of('es')),
                    subtitle: Text(
                        '${_fmt(a.scheduledStart)} · ${a.guide?.displayName ?? 'Sin guía'}'),
                    trailing: _statusLabel(a.status),
                  ),
                ),
          ],
        );
      },
    );
  }

  Widget _statusLabel(ScheduledActivityStatus s) => Text(
        switch (s) {
          ScheduledActivityStatus.pending => 'Pendiente',
          ScheduledActivityStatus.confirmed => 'Confirmada',
          ScheduledActivityStatus.inProgress => 'En curso',
          ScheduledActivityStatus.done => 'Hecha',
          ScheduledActivityStatus.cancelled => 'Cancelada',
        },
        style: const TextStyle(fontSize: 12),
      );

  static String _fmt(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.icon,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: VvSpacing.sm),
        child: TextField(
          controller: controller,
          maxLines: maxLines,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            filled: true,
            fillColor: VvColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(VvRadii.field),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      );
}
