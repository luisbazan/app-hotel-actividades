import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../injection.dart';

/// RF-S5: alta/edición del perfil público de un guía (solo admin).
/// El perfil vive en hotels/{hotelId}/staff — es lo que el huésped
/// ve en su itinerario ("Tu guía: X, 12 años de experiencia").
class GuideFormPage extends StatefulWidget {
  const GuideFormPage({super.key, this.existing});

  final Guide? existing;

  @override
  State<GuideFormPage> createState() => _GuideFormPageState();
}

class _GuideFormPageState extends State<GuideFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name =
      TextEditingController(text: widget.existing?.displayName ?? '');
  late final _photo =
      TextEditingController(text: widget.existing?.photoUrl ?? '');
  late final _years = TextEditingController(
      text: widget.existing?.yearsExperience?.toString() ?? '');
  late final _specialty =
      TextEditingController(text: widget.existing?.specialty ?? '');
  late final _languages = TextEditingController(
      text: widget.existing?.languages.join(', ') ?? '');
  late final _bio = TextEditingController(text: widget.existing?.bio ?? '');
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _saving = false;
  bool _createAccount = false;
  bool _obscure = true;

  /// Email de la cuenta staff ya vinculada al guía — `null` hasta
  /// que se consulta (`_accountChecked`) y si no existe ninguna.
  String? _accountEmail;
  bool _accountChecked = false;

  @override
  void initState() {
    super.initState();
    final id = widget.existing?.id;
    if (id != null && id.isNotEmpty) {
      getIt<GuideRepository>().getGuideAccount(id).then((r) {
        if (!mounted) return;
        setState(() {
          _accountChecked = true;
          if (r case Ok(:final value) when value != null) {
            _accountEmail = value.email;
          }
        });
      });
    }
  }

  /// Reenvía el correo de restablecimiento al correo vinculado —
  /// el guía elige una contraseña nueva desde su propio correo.
  Future<void> _sendReset() async {
    final result =
        await getIt<ResetStaffPassword>()(_accountEmail!);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(switch (result) {
      Ok() => 'Correo de restablecimiento enviado a $_accountEmail.',
      Err(:final failure) =>
        failure.message ?? 'No se pudo enviar el correo.',
    })));
  }

  /// Borra el doc staff/{uid} vinculado (el usuario Auth huérfano
  /// queda sin rol y no puede entrar) — permite crear la cuenta de
  /// nuevo, p. ej. si el correo se tipeó mal.
  Future<void> _unlink() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Desvincular cuenta?'),
        content: Text('Se eliminará el acceso de $_accountEmail. '
            'El perfil del guía no se toca — puedes crear la '
            'cuenta de nuevo con otro correo.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar')),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Desvincular')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final result = await getIt<UnlinkGuideAccount>()(
        widget.existing!.id);
    if (!mounted) return;
    switch (result) {
      case Ok():
        setState(() {
          _accountEmail = null;
          _accountChecked = true;
        });
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'No se pudo desvincular: ${failure.message ?? ''}')));
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name, _photo, _years, _specialty, _languages, _bio,
      _email, _password,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final staff = getIt<StaffSessionHolder>().user;
    final result = await getIt<SaveGuideProfile>()(
      staff?.hotelId ?? 'vira-vira',
      Guide(
        id: widget.existing?.id ?? '',
        displayName: _name.text.trim(),
        photoUrl:
            _photo.text.trim().isEmpty ? null : _photo.text.trim(),
        yearsExperience: int.tryParse(_years.text.trim()),
        specialty: _specialty.text.trim(),
        languages: _languages.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(),
        bio: _bio.text.trim(),
      ),
    );
    if (!mounted) return;

    // Guía guardado → si el admin pidió cuenta de acceso, se crea
    // ligada al perfil (staff/{uid}.guideId = id del guía).
    switch (result) {
      case Ok(:final value):
        if (_createAccount) {
          final acc = await getIt<CreateStaffAccount>()(
            email: _email.text.trim(),
            password: _password.text,
            displayName: _name.text.trim(),
            hotelId: staff?.hotelId ?? 'vira-vira',
            role: StaffRole.guide,
            guideId: value.id,
          );
          if (!mounted) return;
          setState(() => _saving = false);
          switch (acc) {
            case Ok():
              Navigator.of(context).pop(true);
            case Err(:final failure):
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(
                      'Guía guardado, pero la cuenta falló: '
                      '${failure.message ?? failure.runtimeType}')));
          }
          return;
        }
        setState(() => _saving = false);
        Navigator.of(context).pop(true);
      case Err(:final failure):
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error al guardar: ${failure.runtimeType}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
          title: Text(editing ? 'Editar guía' : 'Nuevo guía')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(VvSpacing.md),
          children: [
            _field(_name, 'Nombre completo *',
                icon: Icons.person_outlined, required: true),
            _field(_photo, 'URL de foto (Storage en fase 2)',
                icon: Icons.image_outlined),
            Row(children: [
              Expanded(
                child: _field(_years, 'Años de experiencia',
                    icon: Icons.workspace_premium_outlined,
                    keyboard: TextInputType.number),
              ),
              const SizedBox(width: VvSpacing.sm),
              Expanded(
                child: _field(_specialty, 'Especialidad',
                    icon: Icons.hiking_outlined),
              ),
            ]),
            _field(_languages,
                'Idiomas (separados por comas: es, en, pt)',
                icon: Icons.translate_outlined),
            _field(_bio, 'Bio corta (visible para el huésped)',
                icon: Icons.notes_outlined, maxLines: 3),
            if (getIt<StaffSessionHolder>().user?.role ==
                StaffRole.admin) ...[
              const SizedBox(height: VvSpacing.md),
              const VvSectionLabel('Cuenta de acceso'),
              const SizedBox(height: VvSpacing.xs),
              if (_accountEmail != null) ...[
                Card(
                  color: VvColors.success.withValues(alpha: 0.08),
                  child: ListTile(
                    leading: const Icon(Icons.check_circle,
                        color: VvColors.success),
                    title: Text(_accountEmail!),
                    subtitle: const Text(
                        'El guía ya puede entrar a la staff app '
                        'con su correo y contraseña'),
                  ),
                ),
                Row(
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.mail_outline, size: 18),
                      label: const Text('Enviar restablecimiento'),
                      onPressed: _saving ? null : _sendReset,
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.link_off, size: 18,
                          color: VvColors.error),
                      label: const Text('Desvincular',
                          style: TextStyle(color: VvColors.error)),
                      onPressed: _saving ? null : _unlink,
                    ),
                  ],
                ),
              ]
              else if (_accountChecked ||
                  widget.existing == null) ...[
                Text(
                  'Crea el email y contraseña con los que el guía '
                  'entrará a la staff app para ver su agenda.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Crear cuenta de acceso'),
                  value: _createAccount,
                  onChanged: (v) =>
                      setState(() => _createAccount = v),
                ),
              ],
              if (_createAccount) ...[
                _field(_email, 'Correo del guía *',
                    icon: Icons.mail_outline,
                    keyboard: TextInputType.emailAddress,
                    required: true),
                Padding(
                  padding:
                      const EdgeInsets.only(bottom: VvSpacing.sm),
                  child: TextFormField(
                    controller: _password,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: 'Contraseña temporal *',
                      prefixIcon: const Icon(Icons.lock_outline),
                      filled: true,
                      fillColor: VvColors.surface,
                      border: OutlineInputBorder(
                        borderRadius:
                            BorderRadius.circular(VvRadii.field),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.length < 6)
                            ? 'Mínimo 6 caracteres'
                            : null,
                  ),
                ),
              ],
            ],
            const SizedBox(height: VvSpacing.lg),
            FilledButton.icon(
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar guía'),
              onPressed: _saving ? null : _save,
            ),
            if (_saving) ...[
              const SizedBox(height: VvSpacing.md),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    bool required = false,
    int maxLines = 1,
    IconData? icon,
    TextInputType? keyboard,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: VvSpacing.sm),
        child: TextFormField(
          controller: c,
          maxLines: maxLines,
          keyboardType: keyboard,
          inputFormatters: keyboard == TextInputType.number
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon ?? Icons.edit_outlined),
            filled: true,
            fillColor: VvColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(VvRadii.field),
              borderSide: BorderSide.none,
            ),
          ),
          validator: required
              ? (v) =>
                  (v == null || v.trim().isEmpty) ? 'Requerido' : null
              : null,
        ),
      );
}
