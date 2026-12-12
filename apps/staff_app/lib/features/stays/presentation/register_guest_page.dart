import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../injection.dart';
import 'register_guest_cubit.dart';

/// RF-S2: alta manual del huésped — datos principales de la reserva.
/// El documento (pasaporte/DNI) queda como `documentId`, clave para
/// matchear con sistemas externos (OCR del documento en fase 2).
class RegisterGuestPage extends StatelessWidget {
  const RegisterGuestPage({super.key, this.passport});

  /// Pasaporte leído en el check-in sin reserva encontrada (Tramo 0).
  final PassportData? passport;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => RegisterGuestCubit(getIt()),
        child: _RegisterGuestView(passport: passport),
      );
}

class _RegisterGuestView extends StatefulWidget {
  const _RegisterGuestView({this.passport});

  final PassportData? passport;

  @override
  State<_RegisterGuestView> createState() => _RegisterGuestViewState();
}

class _RegisterGuestViewState extends State<_RegisterGuestView> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _document = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _room = TextEditingController();
  late final TextEditingController _reservation;
  String _language = 'es';
  DateTime _checkIn = DateTime.now();
  late DateTime _checkOut = _checkIn.add(const Duration(days: 3));

  @override
  void initState() {
    super.initState();
    final p = widget.passport;
    if (p != null) {
      _name.text = p.fullName;
      _document.text = p.documentNumber;
    }
    final year = DateTime.now().year;
    final seq = (DateTime.now().millisecondsSinceEpoch % 900 + 100);
    _reservation =
        TextEditingController(text: 'VV-$year-$seq');
  }

  @override
  void dispose() {
    for (final c in [
      _name, _document, _email, _phone, _room, _reservation
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final staff = getIt<StaffSessionHolder>().user;
    final dateFmt = DateFormat('dd/MM/yyyy');
    return BlocConsumer<RegisterGuestCubit, RegisterGuestState>(
      listener: (context, state) {
        if (state is RegisterGuestSuccess) {
          // go() reconstruye la rama /stays → la lista se recarga con
          // la estadía recién creada (pushReplacement la dejaba stale).
          context.go('/stays/${state.stay.id}');
        } else if (state is RegisterGuestFailure) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('No se pudo registrar al huésped.')));
        }
      },
      builder: (context, state) {
        final saving = state is RegisterGuestSaving;
        return Scaffold(
          appBar: AppBar(title: const Text('Registrar huésped')),
          body: SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(VvSpacing.md),
                children: [
                  const VvSectionLabel('Datos principales'),
                  const SizedBox(height: VvSpacing.sm),
                  _field(_name, 'Nombre completo',
                      Icons.person_outline,
                      required: true),
                  _field(
                    _document,
                    'Documento / Pasaporte',
                    Icons.badge_outlined,
                    required: true,
                    hint: 'Se usará para validar identidad',
                  ),
                  _field(_email, 'Correo',
                      Icons.mail_outline,
                      keyboardType: TextInputType.emailAddress),
                  _field(_phone, 'Teléfono',
                      Icons.call_outlined,
                      keyboardType: TextInputType.phone),
                  const SizedBox(height: VvSpacing.sm),
                  const VvSectionLabel('Idioma preferido'),
                  const SizedBox(height: VvSpacing.sm),
                  Wrap(
                    spacing: VvSpacing.sm,
                    children: [
                      for (final (code, label) in [
                        ('es', 'Español'),
                        ('en', 'English'),
                        ('pt', 'Português'),
                      ])
                        ChoiceChip(
                          label: Text(label),
                          selected: _language == code,
                          onSelected: (_) =>
                              setState(() => _language = code),
                        ),
                    ],
                  ),
                  const SizedBox(height: VvSpacing.lg),
                  const VvSectionLabel('Reserva'),
                  const SizedBox(height: VvSpacing.sm),
                  _field(_reservation, 'Código de reserva',
                      Icons.confirmation_number_outlined,
                      required: true),
                  _field(_room, 'Habitación',
                      Icons.meeting_room_outlined),
                  const SizedBox(height: VvSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _dateTile(
                          'Check-in',
                          dateFmt.format(_checkIn),
                          () => _pick(isCheckIn: true),
                        ),
                      ),
                      const SizedBox(width: VvSpacing.sm),
                      Expanded(
                        child: _dateTile(
                          'Check-out',
                          dateFmt.format(_checkOut),
                          () => _pick(isCheckIn: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: VvSpacing.lg),
                  Text(
                    'Después de registrar podrás completar su perfil '
                    'médico y generar su QR de registro.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: VvSpacing.md),
                  FilledButton.icon(
                    icon: const Icon(Icons.person_add_alt),
                    label: const Text('Registrar huésped'),
                    onPressed: saving
                        ? null
                        : () => _submit(staff?.hotelId ?? 'vira-vira'),
                  ),
                  if (saving) ...[
                    const SizedBox(height: VvSpacing.md),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    IconData icon, {
    bool required = false,
    String? hint,
    TextInputType? keyboardType,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: VvSpacing.sm),
        child: TextFormField(
          controller: c,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: Icon(icon),
            filled: true,
            fillColor: VvColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(VvRadii.field),
              borderSide: BorderSide.none,
            ),
          ),
          validator: required
              ? (v) => (v == null || v.trim().isEmpty)
                  ? 'Campo requerido'
                  : null
              : null,
        ),
      );

  Widget _dateTile(String label, String value, VoidCallback onTap) =>
      InkWell(
        borderRadius: BorderRadius.circular(VvRadii.field),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(VvSpacing.md),
          decoration: BoxDecoration(
            color: VvColors.surface,
            borderRadius: BorderRadius.circular(VvRadii.field),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: VvSpacing.xs),
              Text(value,
                  style: Theme.of(context).textTheme.bodyLarge),
            ],
          ),
        ),
      );

  Future<void> _pick({required bool isCheckIn}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isCheckIn ? _checkIn : _checkOut,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (isCheckIn) {
        _checkIn = picked;
        if (_checkOut.isBefore(_checkIn)) {
          _checkOut = _checkIn.add(const Duration(days: 1));
        }
      } else {
        _checkOut = picked;
      }
    });
  }

  void _submit(String hotelId) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<RegisterGuestCubit>().submit(Stay(
          id: '',
          hotelId: hotelId,
          reservationCode: _reservation.text.trim(),
          roomNumber:
              _room.text.trim().isEmpty ? null : _room.text.trim(),
          guest: Guest(
            id: '',
            fullName: _name.text.trim(),
            documentId: _document.text.trim(),
            email: _email.text.trim().isEmpty
                ? null
                : _email.text.trim(),
            phone: _phone.text.trim().isEmpty
                ? null
                : _phone.text.trim(),
            preferredLanguage: _language,
          ),
          checkIn: _checkIn,
          checkOut: _checkOut,
        ));
  }
}
