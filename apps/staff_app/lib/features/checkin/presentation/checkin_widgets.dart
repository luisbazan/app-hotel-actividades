import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

/// Piezas compartidas del Tramo 0 · Check-in del staff (specs/08).

const foodRestrictionLabels = {
  FoodRestriction.vegetarian: 'Vegetariano',
  FoodRestriction.vegan: 'Vegano',
  FoodRestriction.glutenFree: 'Sin gluten',
  FoodRestriction.lactoseFree: 'Sin lactosa',
  FoodRestriction.allergies: 'Alergias',
  FoodRestriction.noAlcohol: 'No bebe alcohol',
  FoodRestriction.other: 'Otro',
};

const fitnessLabels = {
  FitnessLevel.active: 'Activo',
  FitnessLevel.medium: 'Medio',
  FitnessLevel.beginner: 'Principiante',
};

const outdoorLabels = {
  OutdoorExperience.professional: 'Profesional',
  OutdoorExperience.medium: 'Media',
  OutdoorExperience.beginner: 'Principiante',
};

const interestLabels = {
  GuestInterest.trekking: 'Trekking',
  GuestInterest.horseRiding: 'Cabalgata',
  GuestInterest.hotSprings: 'Termas',
  GuestInterest.kayak: 'Kayak',
  GuestInterest.rafting: 'Rafting',
  GuestInterest.floating: 'Floating',
  GuestInterest.bike: 'Bicicleta',
  GuestInterest.standUpPaddle: 'Stand up paddle',
  GuestInterest.fishing: 'Pesca',
  GuestInterest.canopy: 'Canopy',
  GuestInterest.snowActivities: 'Actividades de nieve',
  GuestInterest.culturalExperience: 'Experiencia cultural',
  GuestInterest.haciendaCheeseTour: 'Tour hacienda y quesería',
  GuestInterest.puconTour: 'Tour Pucón',
  GuestInterest.villarricaVolcanoAscent: 'Ascenso Volcán Villarrica',
  GuestInterest.helicopter: 'Helicóptero',
};

const _months = [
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

/// "12–14 nov" (mismo mes) o "30 nov – 2 dic".
String stayRange(Stay s) {
  final a = s.checkIn, b = s.checkOut;
  String m(DateTime d) => _months[d.month - 1];
  return a.month == b.month && a.year == b.year
      ? '${a.day}–${b.day} ${m(b)}'
      : '${a.day} ${m(a)} – ${b.day} ${m(b)}';
}

String nightsLabel(Stay s) =>
    '${s.nights} ${s.nights == 1 ? 'noche' : 'noches'}';

/// Encabezado con botón circular de volver ("Recepción · Check-in").
class CheckInHeader extends StatelessWidget {
  const CheckInHeader({super.key, required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      VvSpacing.md,
      VvSpacing.sm,
      VvSpacing.md,
      VvSpacing.sm,
    ),
    child: Row(
      children: [
        Material(
          color: VvColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: VvColors.surfaceMuted),
          ),
          child: IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Volver',
            onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          ),
        ),
        const SizedBox(width: VvSpacing.md),
        Expanded(
          child: Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

/// Stepper «1 Perfil y salud · 2 Intereses · 3 Plan por día».
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step});

  /// 1-based.
  final int step;

  static const labels = ['Perfil y salud', 'Intereses', 'Plan por día'];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget dot(int i) {
      final done = i < step, on = i == step;
      return Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done
              ? VvColors.success
              : on
              ? VvColors.text
              : VvColors.surface,
          border: Border.all(
            color: done || on ? Colors.transparent : VvColors.border,
          ),
        ),
        child: done
            ? const Icon(Icons.check, size: 14, color: VvColors.surface)
            : Text(
                '$i',
                style: t.labelSmall?.copyWith(
                  color: on ? VvColors.surface : VvColors.text,
                ),
              ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: VvSpacing.lg),
      child: Column(
        children: [
          Row(
            children: [
              for (var i = 1; i <= labels.length; i++) ...[
                if (i > 1)
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i <= step ? VvColors.success : VvColors.border,
                    ),
                  ),
                dot(i),
              ],
            ],
          ),
          const SizedBox(height: VvSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 1; i <= labels.length; i++)
                Text(
                  labels[i - 1],
                  style: (i == step ? t.labelMedium : t.labelSmall)?.copyWith(
                    fontWeight: i == step ? FontWeight.w700 : null,
                    color: i == step ? VvColors.text : VvColors.textMuted,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// «SM» para Sarah Miller.
String initialsOf(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((w) => w.isNotEmpty)
    .take(2)
    .map((w) => w[0].toUpperCase())
    .join();

/// Círculo beige con las iniciales del huésped.
class GuestAvatar extends StatelessWidget {
  const GuestAvatar(this.name, {super.key, this.size = 32, this.checked = false});

  final String name;
  final double size;

  /// Check verde (participa).
  final bool checked;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size + (checked ? 4 : 0),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: VvColors.surfaceMuted,
            border: Border.all(color: VvColors.surface, width: 1.5),
          ),
          child: Text(
            initialsOf(name),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: size * 0.34,
              color: VvColors.text,
            ),
          ),
        ),
        if (checked)
          const Positioned(
            right: 0,
            top: 0,
            child: CircleAvatar(
              radius: 8,
              backgroundColor: VvColors.success,
              child: Icon(Icons.check, size: 11, color: VvColors.surface),
            ),
          ),
      ],
    ),
  );
}

const _weekdaysShort = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

/// «Día 1 · jue».
String dayTabLabel(int i, DateTime d) =>
    'Día ${i + 1} · ${_weekdaysShort[d.weekday - 1]}';

/// «10:00–14:00».
String hourRange(DateTime start, DateTime end) => '${hm(start)}–${hm(end)}';

String hm(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// «Sarah y Jan Miller» / «Sarah, Jan y Tomás».
String firstNamesList(List<Guest> guests) {
  final names = [for (final g in guests) g.firstName];
  if (names.length < 2) return names.join();
  return '${names.sublist(0, names.length - 1).join(', ')} y ${names.last}';
}

/// Grupo de chips (selección simple o múltiple).
class ChipGroup<T> extends StatelessWidget {
  const ChipGroup({
    super.key,
    required this.labels,
    required this.selected,
    required this.onToggle,
  });

  final Map<T, String> labels;
  final Set<T> selected;
  final ValueChanged<T> onToggle;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: VvSpacing.sm,
    runSpacing: VvSpacing.sm,
    children: [
      for (final e in labels.entries)
        FilterChip(
          label: Text(e.value),
          selected: selected.contains(e.key),
          showCheckmark: false,
          selectedColor: VvColors.text,
          labelStyle: TextStyle(
            color: selected.contains(e.key) ? VvColors.surface : VvColors.text,
          ),
          backgroundColor: VvColors.surface,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected.contains(e.key)
                  ? VvColors.text
                  : VvColors.surfaceMuted,
            ),
          ),
          onSelected: (_) => onToggle(e.key),
        ),
    ],
  );
}

enum NoteTone { neutral, success, info }

/// Aviso con ícono: gris ("Preferencias de la agencia…"), verde
/// ("Reserva encontrada…") o azul (informativo).
class CheckInNote extends StatelessWidget {
  const CheckInNote({
    super.key,
    required this.text,
    this.title,
    this.icon = Icons.info_outline,
    this.tone = NoteTone.neutral,
  });

  final String? title;
  final String text;
  final IconData icon;
  final NoteTone tone;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final (bg, border, fg) = switch (tone) {
      NoteTone.neutral => (
        VvColors.surfaceMuted,
        VvColors.border,
        VvColors.text,
      ),
      NoteTone.success => (
        VvColors.successSoft,
        VvColors.success.withValues(alpha: 0.25),
        VvColors.success,
      ),
      NoteTone.info => (
        VvColors.infoSoft,
        VvColors.info.withValues(alpha: 0.2),
        VvColors.info,
      ),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(VvSpacing.md),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(VvRadii.field),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: VvSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title!,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                Text(
                  text,
                  style: tone == NoteTone.neutral
                      ? t.bodySmall?.copyWith(color: VvColors.text)
                      : t.bodySmall?.copyWith(color: fg),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta blanca con filas etiqueta → valor.
class InfoRowsCard extends StatelessWidget {
  const InfoRowsCard({super.key, required this.rows, this.wideLabels = false});

  final List<(String, Widget)> rows;

  /// La etiqueta usa el ancho libre y el valor solo el que necesita
  /// (p. ej. «Huésped 1 · nombre largo» → «Escaneado»).
  final bool wideLabels;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: VvSpacing.md),
      decoration: BoxDecoration(
        color: VvColors.surface,
        borderRadius: BorderRadius.circular(VvRadii.field),
        border: Border.all(color: VvColors.border),
      ),
      child: Column(
        children: [
          for (final (i, (label, value)) in rows.indexed)
            Container(
              padding: const EdgeInsets.symmetric(vertical: VvSpacing.md),
              decoration: BoxDecoration(
                border: i == rows.length - 1
                    ? null
                    : const Border(
                        bottom: BorderSide(color: VvColors.surfaceMuted),
                      ),
              ),
              child: Row(
                children: [
                  if (wideLabels)
                    Expanded(child: _label(t, label))
                  else
                    _label(t, label),
                  const SizedBox(width: VvSpacing.md),
                  if (wideLabels)
                    _value(t, value)
                  else
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _value(t, value),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _label(TextTheme t, String label) =>
      Text(label, style: t.bodyMedium?.copyWith(color: VvColors.textMuted));

  Widget _value(TextTheme t, Widget value) => DefaultTextStyle.merge(
    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
    textAlign: TextAlign.right,
    child: value,
  );
}

/// Barra inferior con el botón principal del paso y texto opcional.
class CheckInBottomBar extends StatelessWidget {
  const CheckInBottomBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.caption,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? caption;
  final bool busy;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      border: Border(top: BorderSide(color: VvColors.surfaceMuted)),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          VvSpacing.lg,
          VvSpacing.md,
          VvSpacing.lg,
          VvSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: busy ? null : onPressed,
                child: busy
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(label),
              ),
            ),
            if (caption != null) ...[
              const SizedBox(height: VvSpacing.sm),
              Text(caption!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    ),
  );
}
