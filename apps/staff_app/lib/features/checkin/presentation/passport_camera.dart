import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';

import 'passport_ocr.dart';

/// Visor de cámara que lee la zona MRZ del pasaporte con OCR on-device
/// (Vision/ML Kit) y entrega el [PassportData] validado por dígitos de control.
/// Toma una foto cada [interval] mientras [active] — evita convertir
/// frames crudos por plataforma.
class PassportCamera extends StatefulWidget {
  const PassportCamera({
    super.key,
    required this.active,
    required this.onPassport,
    this.onManualEntry,
    this.interval = const Duration(milliseconds: 1200),
  });

  final bool active;
  final ValueChanged<PassportData> onPassport;

  /// Respaldo sin cámara o sin permiso: buscar por N° de pasaporte.
  final VoidCallback? onManualEntry;
  final Duration interval;

  @override
  State<PassportCamera> createState() => _PassportCameraState();
}

class _PassportCameraState extends State<PassportCamera>
    with WidgetsBindingObserver {
  CameraController? _controller;
  Timer? _timer;
  bool _busy = false;
  bool _initializing = false;
  _CameraIssue? _issue;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_init());
  }

  Future<void> _init() async {
    if (_initializing) return;
    _initializing = true;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) setState(() => _issue = _CameraIssue.unavailable);
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _issue = null;
      });
      _timer?.cancel();
      _timer = Timer.periodic(widget.interval, (_) => _capture());
    } on CameraException catch (e) {
      final denied =
          e.code.contains('AccessDenied') ||
          e.code.contains('AccessRestricted') ||
          e.code.contains('Permission');
      if (mounted) {
        setState(
          () =>
              _issue = denied ? _CameraIssue.denied : _CameraIssue.unavailable,
        );
      }
    } on Object {
      if (mounted) setState(() => _issue = _CameraIssue.unavailable);
    } finally {
      _initializing = false;
    }
  }

  Future<void> _capture() async {
    final c = _controller;
    if (!widget.active || _busy || c == null || !c.value.isInitialized) {
      return;
    }
    _busy = true;
    try {
      final shot = await c.takePicture();
      final text = await PassportOcr.recognize(shot.path);
      unawaited(File(shot.path).delete().catchError((_) => File(shot.path)));
      final passport = MrzParser.parse(text);
      if (passport != null && widget.active && mounted) {
        widget.onPassport(passport);
      }
    } on Object {
      // Lectura fallida: se reintenta en el siguiente ciclo.
    } finally {
      _busy = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (state == AppLifecycleState.inactive && c != null) {
      _timer?.cancel();
      _controller = null;
      unawaited(c.dispose());
    } else if (state == AppLifecycleState.resumed && c == null) {
      // Al volver de Ajustes (o del diálogo de permiso) se reintenta.
      unawaited(_init());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    return ClipRRect(
      borderRadius: BorderRadius.circular(VvRadii.card),
      child: ColoredBox(
        color: VvColors.scanner,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (c != null && c.value.isInitialized)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: c.value.previewSize?.height ?? 1,
                  height: c.value.previewSize?.width ?? 1,
                  child: CameraPreview(c),
                ),
              )
            else if (_issue case final issue?)
              _IssueView(issue, onManualEntry: widget.onManualEntry),
            if (_issue == null)
              const Padding(
                padding: EdgeInsets.all(40),
                child: CustomPaint(painter: _FramePainter()),
              ),
            if (!widget.active)
              const ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: Icon(
                    Icons.check_circle,
                    color: Colors.white,
                    size: 56,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _CameraIssue { denied, unavailable }

/// Sin permiso o sin cámara: explica y ofrece Ajustes / ingreso manual.
class _IssueView extends StatelessWidget {
  const _IssueView(this.issue, {this.onManualEntry});

  final _CameraIssue issue;
  final VoidCallback? onManualEntry;

  @override
  Widget build(BuildContext context) {
    final denied = issue == _CameraIssue.denied;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied ? Icons.no_photography_outlined : Icons.videocam_off,
              color: Colors.white70,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              denied
                  ? 'La app no tiene permiso para usar la cámara. '
                        'Habilítalo en Ajustes o busca la reserva con el '
                        'N° de pasaporte.'
                  : 'Cámara no disponible. Busca la reserva con el '
                        'N° de pasaporte.',
              style: const TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (denied)
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
                icon: const Icon(Icons.settings),
                label: const Text('Abrir Ajustes'),
                onPressed: () => unawaited(PassportOcr.openAppSettings()),
              ),
            if (onManualEntry != null)
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                icon: const Icon(Icons.keyboard),
                label: const Text('Ingresar N° de pasaporte'),
                onPressed: onManualEntry,
              ),
          ],
        ),
      ),
    );
  }
}

/// Esquinas del marco de lectura.
class _FramePainter extends CustomPainter {
  const _FramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 44.0, r = 14.0;
    final w = size.width, h = size.height;
    Path corner(Offset o, double dx, double dy) => Path()
      ..moveTo(o.dx, o.dy + dy * l)
      ..lineTo(o.dx, o.dy + dy * r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + dx * r, o.dy)
      ..lineTo(o.dx + dx * l, o.dy);
    canvas
      ..drawPath(corner(Offset.zero, 1, 1), p)
      ..drawPath(corner(Offset(w, 0), -1, 1), p)
      ..drawPath(corner(Offset(0, h), 1, -1), p)
      ..drawPath(corner(Offset(w, h), -1, -1), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
