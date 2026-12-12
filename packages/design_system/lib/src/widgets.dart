import 'package:flutter/material.dart';

import 'tokens.dart';

/// Etiqueta de sección en versalitas ("TU GUÍA", "QUÉ LLEVAR").
class VvSectionLabel extends StatelessWidget {
  const VvSectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color ?? VvColors.textMuted),
      );
}

/// Badge "Guardado sin señal" — toda acción offline lo dice (specs/08).
class OfflineBadge extends StatelessWidget {
  const OfflineBadge({super.key, this.label = 'Guardado sin señal'});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: VvSpacing.sm,
          vertical: VvSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: VvColors.surfaceMuted,
          borderRadius: BorderRadius.circular(VvRadii.chip),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined,
                size: 14, color: VvColors.textMuted),
            const SizedBox(width: VvSpacing.xs),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      );
}

/// Badge de aviso tipo "Nuevo horario" (RF-H7).
class VvNoticeBadge extends StatelessWidget {
  const VvNoticeBadge({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(VvSpacing.md),
        decoration: BoxDecoration(
          color: VvColors.accentSoft,
          borderRadius: BorderRadius.circular(VvRadii.field),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.schedule, size: 18, color: VvColors.text),
            const SizedBox(width: VvSpacing.sm),
            Expanded(
              child: Text(text,
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
          ],
        ),
      );
}

/// Ítem del checklist "Qué llevar" (Llevo · n de N listos).
class VvChecklistItem extends StatelessWidget {
  const VvChecklistItem({
    super.key,
    required this.label,
    required this.checked,
    this.onChanged,
    this.dark = false,
  });

  final String label;
  final bool checked;
  final ValueChanged<bool>? onChanged;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? VvColors.onPrimary : VvColors.text;
    return InkWell(
      onTap: onChanged == null ? null : () => onChanged!(!checked),
      borderRadius: BorderRadius.circular(VvRadii.field),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: VvSpacing.xs),
        child: Row(
          children: [
            Icon(
              checked ? Icons.check_box : Icons.check_box_outline_blank,
              size: 20,
              color: dark ? VvColors.onPrimary : VvColors.primary,
            ),
            const SizedBox(width: VvSpacing.sm),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: fg,
                    decoration: checked ? TextDecoration.lineThrough : null,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila de etapa del itinerario con hora (P7 — "Itinerario" del guía).
class VvStageRow extends StatelessWidget {
  const VvStageRow({
    super.key,
    required this.order,
    required this.name,
    this.subtitle,
    this.time,
    this.isFirst = false,
    this.isLast = false,
    this.done = false,
  });

  final int order;
  final String name;
  final String? subtitle;
  final String? time;
  final bool isFirst;
  final bool isLast;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              if (!isFirst)
                Container(width: 1, height: 8, color: VvColors.textMuted),
              CircleAvatar(
                radius: 12,
                backgroundColor:
                    done ? VvColors.primary : VvColors.surfaceMuted,
                child: done
                    ? const Icon(Icons.check, size: 14, color: VvColors.onPrimary)
                    : Text('$order',
                        style: theme.bodySmall
                            ?.copyWith(color: VvColors.text)),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 1, color: VvColors.textMuted),
                ),
            ],
          ),
          const SizedBox(width: VvSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: VvSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(name, style: theme.titleMedium),
                      if (time != null)
                        Text(time!, style: theme.bodyMedium),
                    ],
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: theme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fila de calificación 1-tap: Malo / Regular / Bueno / Excelente (P3).
class VvRatingRow extends StatelessWidget {
  const VvRatingRow({
    super.key,
    required this.labels,
    required this.onSelected,
    this.selected,
  });

  /// 4 etiquetas localizadas en orden poor→excellent.
  final List<String> labels;
  final ValueChanged<int> onSelected;
  final int? selected;

  static const _icons = [
    Icons.sentiment_very_dissatisfied,
    Icons.sentiment_neutral,
    Icons.sentiment_satisfied,
    Icons.sentiment_very_satisfied,
  ];

  @override
  Widget build(BuildContext context) {
    assert(labels.length == 4);
    return Row(
      children: List.generate(4, (i) {
        final isSel = selected == i;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: InkWell(
              onTap: () => onSelected(i),
              borderRadius: BorderRadius.circular(VvRadii.field),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: VvSpacing.sm),
                decoration: BoxDecoration(
                  color: isSel ? VvColors.primary : VvColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(VvRadii.field),
                ),
                child: Column(
                  children: [
                    Icon(_icons[i],
                        size: 22,
                        color:
                            isSel ? VvColors.onPrimary : VvColors.textMuted),
                    const SizedBox(height: VvSpacing.xs),
                    Text(
                      labels[i],
                      style:
                          Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: isSel
                                    ? VvColors.onPrimary
                                    : VvColors.textMuted,
                              ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// Bloque placeholder animado ("skeleton") — comunica "cargando" sin
/// dejar la pantalla en blanco mientras llegan los datos (RNF-6).
class VvSkeleton extends StatefulWidget {
  const VvSkeleton({
    super.key,
    this.width,
    this.height = 16,
    this.radius = VvRadii.chip,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  State<VvSkeleton> createState() => _VvSkeletonState();
}

class _VvSkeletonState extends State<VvSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: VvColors.surfaceMuted.withValues(
                alpha: 0.5 + 0.5 * _controller.value),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
      );
}

/// Skeleton con forma de tarjeta de actividad (imagen + líneas de texto).
class VvSkeletonCard extends StatelessWidget {
  const VvSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(VvSpacing.md),
        decoration: BoxDecoration(
          color: VvColors.surface,
          borderRadius: BorderRadius.circular(VvRadii.card),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            VvSkeleton(height: 90, radius: VvRadii.card),
            SizedBox(height: VvSpacing.sm),
            VvSkeleton(width: 140, height: 18),
            SizedBox(height: VvSpacing.xs),
            VvSkeleton(width: 90, height: 12),
          ],
        ),
      );
}

/// Lista de tarjetas skeleton — estado "cargando" de itinerario/agenda.
class VvSkeletonList extends StatelessWidget {
  const VvSkeletonList({super.key, this.itemCount = 2});

  final int itemCount;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (var i = 0; i < itemCount; i++) ...[
            if (i > 0) const SizedBox(height: VvSpacing.md),
            const VvSkeletonCard(),
          ],
        ],
      );
}

/// Logo &BEYOND del login staff.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.height = 60});

  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/andbeyond-logo.png',
    package: 'design_system',
    height: height,
    semanticLabel: '&BEYOND',
  );
}
