import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';

/// "Impacto" — Fundación Wild Impact + donación cargo a habitación
/// (RF-H20, spec 08). El pledge solo registra el compromiso; el cobro
/// se hace en el folio al check-out (spec 01, supuesto 1).
class ImpactPage extends StatefulWidget {
  const ImpactPage({super.key});

  @override
  State<ImpactPage> createState() => _ImpactPageState();
}

class _ImpactPageState extends State<ImpactPage> {
  static const _amounts = [10.0, 25.0, 50.0, 100.0];
  static const _foundationId = 'wild-impact';

  double? _amount;
  bool _sending = false;
  bool _pledged = false;

  Future<void> _pledge() async {
    if (_amount == null || _sending) return;
    setState(() => _sending = true);
    final stayId =
        getIt<GuestSessionHolder>().session?.stayId ?? '';
    final result = await getIt<PledgeDonation>()(
      stayId: stayId,
      foundationId: _foundationId,
      amount: _amount!,
    );
    if (!mounted) return;
    if (result.isErr) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.failureOrNull?.message ?? "Error")),
      );
      setState(() => _sending = false);
      return;
    }
    setState(() {
      _pledged = true;
      _sending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(VvSpacing.md),
        children: [
          Text(l10n.impactTitle,
              style: Theme.of(context).textTheme.displayMedium),
          const SizedBox(height: VvSpacing.lg),
          Container(
            padding: const EdgeInsets.all(VvSpacing.lg),
            decoration: BoxDecoration(
              color: VvColors.primary,
              borderRadius:
                  BorderRadius.circular(VvRadii.cardLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Fundación Wild Impact',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(color: VvColors.onPrimary)),
                const SizedBox(height: VvSpacing.sm),
                Text(l10n.foundationDesc,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: VvColors.onPrimary)),
              ],
            ),
          ),
          const SizedBox(height: VvSpacing.lg),
          if (_pledged)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(VvSpacing.lg),
                child: Column(
                  children: [
                    const Icon(Icons.volunteer_activism,
                        color: VvColors.success, size: 40),
                    const SizedBox(height: VvSpacing.sm),
                    Text(l10n.donationThanks,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              ),
            )
          else ...[
            VvSectionLabel(l10n.donateAmount),
            const SizedBox(height: VvSpacing.sm),
            Wrap(
              spacing: VvSpacing.sm,
              children: [
                for (final a in _amounts)
                  ChoiceChip(
                    label: Text('US\$${a.toInt()}'),
                    selected: _amount == a,
                    onSelected: (_) => setState(() => _amount = a),
                  ),
              ],
            ),
            const SizedBox(height: VvSpacing.md),
            Row(
              children: [
                const Icon(Icons.hotel_outlined,
                    size: 18, color: VvColors.textMuted),
                const SizedBox(width: VvSpacing.sm),
                Text(l10n.roomCharge,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: VvSpacing.lg),
            FilledButton(
              onPressed: _amount == null || _sending ? null : _pledge,
              child: _sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: VvColors.onPrimary),
                    )
                  : Text(l10n.donate),
            ),
          ],
        ],
      ),
    );
  }
}
