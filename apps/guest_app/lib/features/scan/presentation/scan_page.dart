import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';

/// Escáner de checkpoints del lodge/sendero (RF-H12, P5).
/// El escaneo se registra local sin señal y sincroniza después —
/// el resultado muestra si quedó sincronizado o en cola.
class CheckpointScanPage extends StatefulWidget {
  const CheckpointScanPage({super.key});

  @override
  State<CheckpointScanPage> createState() => _CheckpointScanPageState();
}

class _CheckpointScanPageState extends State<CheckpointScanPage> {
  bool _busy = false;

  Future<void> _onCode(String code) async {
    if (_busy) return;
    setState(() => _busy = true);
    final stayId =
        getIt<GuestSessionHolder>().session?.stayId ?? '';
    final result =
        await getIt<RecordCheckpointScan>()(stayId: stayId, code: code);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        await showModalBottomSheet<void>(
          context: context,
          builder: (_) => _ScanResultSheet(scan: value),
        );
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message ?? 'Error')),
        );
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(l10n.scanCheckpoint),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              final code = capture.barcodes.firstOrNull?.rawValue;
              if (code != null) _onCode(code);
            },
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(VvSpacing.lg),
              child: Text(
                _busy ? '…' : l10n.scanCheckpointHint,
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanResultSheet extends StatelessWidget {
  const _ScanResultSheet({required this.scan});

  final CheckpointScan scan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    // QR de asistencia del guía (ACT-…-IN/OUT): mensaje propio;
    // cualquier otro código muestra el label del checkpoint o el
    // código crudo si aún no se resolvió.
    final label = scan.checkpoint?.label.of(lang) ??
        (ActivityScanCode.isActivityScan(scan.checkpointCode)
            ? (ActivityScanCode.isStart(scan.checkpointCode)
                ? l10n.activityStartRegistered
                : l10n.activityReturnRegistered)
            : scan.checkpointCode);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(VvSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle,
                    color: VvColors.success, size: 28),
                const SizedBox(width: VvSpacing.sm),
                Expanded(
                  child: Text(l10n.checkpointScanned,
                      style:
                          Theme.of(context).textTheme.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: VvSpacing.md),
            Text(label,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: VvSpacing.sm),
            OfflineBadge(
              label: scan.isSynced
                  ? l10n.syncedLabel
                  : l10n.queuedOffline,
            ),
            const SizedBox(height: VvSpacing.lg),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.details),
            ),
          ],
        ),
      ),
    );
  }
}
