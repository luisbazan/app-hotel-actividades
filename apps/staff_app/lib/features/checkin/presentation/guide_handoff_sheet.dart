import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../../injection.dart';

/// Elección de recepción: bandeja de guías ([guide] nulo) o un guía.
final class GuideHandoffChoice {
  const GuideHandoffChoice([this.guide]);
  final Guide? guide;
}

/// Confirmación que muestra el inicio de recepción tras el envío.
String handoffNotice(String who, Guide? guide) => guide == null
    ? '$who quedó en la bandeja de guías.'
    : '${guide.displayName.trim().split(' ').first} recibió la ficha de '
          '$who.';

/// R.1 / R.1b — «¿Quién completa la ficha?».
Future<GuideHandoffChoice?> showGuideHandoffSheet(
  BuildContext context, {
  required String subtitle,
}) => showModalBottomSheet<GuideHandoffChoice>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: VvColors.background,
  builder: (_) => _HandoffSheet(subtitle: subtitle),
);

class _HandoffSheet extends StatefulWidget {
  const _HandoffSheet({required this.subtitle});

  final String subtitle;

  @override
  State<_HandoffSheet> createState() => _HandoffSheetState();
}

class _HandoffSheetState extends State<_HandoffSheet> {
  bool _pickGuide = false;
  Guide? _guide;
  List<Guide>? _guides;
  Map<String, int> _load = const {};

  String get _hotelId =>
      getIt<StaffSessionHolder>().user?.hotelId ?? 'vira-vira';

  Future<void> _fetchGuides() async {
    final (guides, stays) = await (
      getIt<GetHotelGuides>()(_hotelId),
      getIt<SearchStays>()(StayQuery(hotelId: _hotelId)),
    ).wait;
    final load = <String, int>{};
    for (final s in stays.valueOrNull ?? const <StaySummary>[]) {
      final id = s.handoff?.guideId;
      if (id != null) load[id] = (load[id] ?? 0) + 1;
    }
    if (!mounted) return;
    setState(() {
      _guides = guides.valueOrNull ?? const [];
      _load = load;
      _guide = _guides!.isEmpty ? null : _guides!.first;
    });
  }

  String _loadLabel(Guide g) => switch (_load[g.id] ?? 0) {
    0 => 'Libre · sin fichas',
    1 => '1 ficha en curso',
    final n => '$n fichas en curso',
  };

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final guides = _guides;
    final options = <Widget>[
      if (!_pickGuide) ...[
        _Option(
          icon: Icons.inbox_outlined,
          title: 'Dejar en la bandeja de guías',
          subtitle: 'La toma el primer guía disponible.',
          selected: true,
          onTap: () {},
        ),
        _Option(
          icon: Icons.person_outline,
          title: 'Asignar a un guía',
          subtitle: 'Elige quién completa la ficha.',
          selected: false,
          onTap: () {
            setState(() => _pickGuide = true);
            _fetchGuides();
          },
        ),
      ] else if (guides == null)
        const Padding(
          padding: EdgeInsets.all(VvSpacing.lg),
          child: Center(child: CircularProgressIndicator()),
        )
      else ...[
        if (guides.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: VvSpacing.sm),
            child: Text('No hay guías registrados.', style: t.bodySmall),
          ),
        for (final g in guides)
          _Option(
            icon: Icons.person_outline,
            title: g.displayName,
            subtitle: _loadLabel(g),
            selected: _guide == g,
            onTap: () => setState(() => _guide = g),
          ),
        _Option(
          icon: Icons.inbox_outlined,
          title: 'Dejar en la bandeja de guías',
          subtitle: 'La toma el primer guía disponible.',
          selected: _guide == null,
          onTap: () => setState(() => _guide = null),
        ),
      ],
    ];
    final firstName = _guide?.displayName.trim().split(' ').first;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            VvSpacing.lg,
            0,
            VvSpacing.lg,
            VvSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _pickGuide ? 'Asignar a un guía' : '¿Quién completa la ficha?',
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                '${widget.subtitle} · Activity Planning',
                style: t.bodySmall,
              ),
              const SizedBox(height: VvSpacing.md),
              Flexible(child: ListView(shrinkWrap: true, children: options)),
              const SizedBox(height: VvSpacing.sm),
              FilledButton(
                onPressed: _pickGuide && guides == null
                    ? null
                    : () => Navigator.of(
                        context,
                      ).pop(GuideHandoffChoice(_pickGuide ? _guide : null)),
                child: Text(
                  firstName != null && _pickGuide
                      ? 'Asignar a $firstName'
                      : 'Enviar a la bandeja',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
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
          side: BorderSide(
            color: selected ? VvColors.text : VvColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(VvSpacing.md),
            child: Row(
              children: [
                Icon(icon, size: 20, color: VvColors.text),
                const SizedBox(width: VvSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: t.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(subtitle, style: t.bodySmall),
                    ],
                  ),
                ),
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? VvColors.text : VvColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
