import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../injection.dart';
import 'catalog_page.dart' show categoryLabels;

/// RF-S5: alta/edición manual de una actividad del catálogo.
/// Nombre y descripción se capturan en es/en/pt (es obligatorio).
class ActivityFormPage extends StatefulWidget {
  const ActivityFormPage({super.key, this.existing});

  /// Si viene, edita; si no, crea.
  final Activity? existing;

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _nameEs = TextEditingController(
      text: widget.existing?.name.of('es') ?? '');
  late final _nameEn = TextEditingController(
      text: widget.existing?.name.of('en') ?? '');
  late final _namePt = TextEditingController(
      text: widget.existing?.name.of('pt') ?? '');
  late final _descEs = TextEditingController(
      text: widget.existing?.description.of('es') ?? '');
  late final _descEn = TextEditingController(
      text: widget.existing?.description.of('en') ?? '');
  late final _descPt = TextEditingController(
      text: widget.existing?.description.of('pt') ?? '');
  late final _meetingPoint = TextEditingController(
      text: widget.existing?.meetingPoint ?? '');
  late final _duration = TextEditingController(
      text: widget.existing?.durationMinutes.toString() ?? '');
  late final _distance = TextEditingController(
      text: widget.existing?.distanceKm?.toString() ?? '');
  late final _whatToBring = TextEditingController(
      text: widget.existing == null
          ? ''
          : widget.existing!.whatToBring.map((t) => t.of('es')).join(', '));
  late final _imageUrl =
      TextEditingController(text: widget.existing?.imageUrl ?? '');
  late ActivityCategory _category =
      widget.existing?.category ?? ActivityCategory.trekking;
  late Difficulty _difficulty =
      widget.existing?.difficulty ?? Difficulty.moderate;
  late bool _isActive = widget.existing?.isActive ?? true;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [
      _nameEs, _nameEn, _namePt, _descEs, _descEn, _descPt,
      _meetingPoint, _duration, _distance, _whatToBring, _imageUrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  LocalizedText _l10n(TextEditingController es, TextEditingController en,
      TextEditingController pt) {
    final t = {
      'es': es.text.trim(),
      if (en.text.trim().isNotEmpty) 'en': en.text.trim(),
      if (pt.text.trim().isNotEmpty) 'pt': pt.text.trim(),
    };
    return LocalizedText(t);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    final staff = getIt<StaffSessionHolder>().user;
    final result = await getIt<SaveCatalogActivity>()(
      Activity(
        id: widget.existing?.id ?? '',
        hotelId: staff?.hotelId ?? 'vira-vira',
        name: _l10n(_nameEs, _nameEn, _namePt),
        description: _l10n(_descEs, _descEn, _descPt),
        meetingPoint: _meetingPoint.text.trim(),
        durationMinutes: int.tryParse(_duration.text.trim()) ?? 0,
        category: _category,
        distanceKm: double.tryParse(_distance.text.trim()),
        difficulty: _difficulty,
        whatToBring: _whatToBring.text
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .map(LocalizedText.single)
            .toList(),
        imageUrl: _imageUrl.text.trim().isEmpty
            ? null
            : _imageUrl.text.trim(),
        isActive: _isActive,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        Navigator.of(context).pop(true);
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Error al guardar: ${failure.runtimeType}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
          title: Text(editing ? 'Editar actividad' : 'Nueva actividad')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(VvSpacing.md),
          children: [
            const VvSectionLabel('Nombre (es obligatorio)'),
            const SizedBox(height: VvSpacing.sm),
            _field(_nameEs, 'Español *', required: true),
            _field(_nameEn, 'English'),
            _field(_namePt, 'Português'),
            const SizedBox(height: VvSpacing.sm),
            const VvSectionLabel('Descripción'),
            const SizedBox(height: VvSpacing.sm),
            _field(_descEs, 'Español', required: true, maxLines: 3),
            _field(_descEn, 'English', maxLines: 2),
            _field(_descPt, 'Português', maxLines: 2),
            const SizedBox(height: VvSpacing.sm),
            const VvSectionLabel('Clasificación'),
            const SizedBox(height: VvSpacing.sm),
            DropdownButtonFormField<ActivityCategory>(
              initialValue: _category,
              decoration: _deco('Categoría', Icons.category_outlined),
              items: [
                for (final c in ActivityCategory.values)
                  DropdownMenuItem(
                      value: c, child: Text(categoryLabels[c]!)),
              ],
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: VvSpacing.sm),
            DropdownButtonFormField<Difficulty>(
              initialValue: _difficulty,
              decoration: _deco('Dificultad', Icons.terrain),
              items: const [
                DropdownMenuItem(
                    value: Difficulty.easy, child: Text('Fácil')),
                DropdownMenuItem(
                    value: Difficulty.moderate, child: Text('Moderada')),
                DropdownMenuItem(
                    value: Difficulty.hard, child: Text('Exigente')),
              ],
              onChanged: (v) => setState(() => _difficulty = v!),
            ),
            const SizedBox(height: VvSpacing.sm),
            const VvSectionLabel('Logística'),
            const SizedBox(height: VvSpacing.sm),
            _field(_meetingPoint, 'Punto de encuentro',
                icon: Icons.place_outlined),
            Row(children: [
              Expanded(
                child: _field(_duration, 'Duración (min) *',
                    icon: Icons.schedule,
                    required: true,
                    keyboard: TextInputType.number),
              ),
              const SizedBox(width: VvSpacing.sm),
              Expanded(
                child: _field(_distance, 'Distancia (km)',
                    icon: Icons.straighten,
                    keyboard: const TextInputType.numberWithOptions(
                        decimal: true)),
              ),
            ]),
            _field(_whatToBring,
                'Qué llevar (separado por comas, es)',
                icon: Icons.backpack_outlined),
            _field(_imageUrl, 'URL de foto (Storage en fase 2)',
                icon: Icons.image_outlined),
            SwitchListTile(
              title: const Text('Activa en el catálogo'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            const SizedBox(height: VvSpacing.lg),
            FilledButton.icon(
              icon: const Icon(Icons.save_outlined),
              label: const Text('Guardar actividad'),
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

  InputDecoration _deco(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: VvColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VvRadii.field),
          borderSide: BorderSide.none,
        ),
      );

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
          decoration: _deco(label, icon ?? Icons.edit_outlined),
          validator: required
              ? (v) => (v == null || v.trim().isEmpty)
                  ? 'Requerido'
                  : null
              : null,
        ),
      );
}
