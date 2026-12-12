import 'dart:async';

import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../l10n/app_localizations.dart';

/// Mapa del sendero — 100% funcional sin señal: el track y los
/// waypoints vienen del paquete local (sincronizado en el hotel) y la
/// posición sale del GPS del teléfono (satélite, no red).
/// TODO(fase-2): TileLayer con MBTiles de la región — hoy el track se
/// dibuja sobre fondo neutro (opción A del diseño offline).
class TrailMapPage extends StatefulWidget {
  const TrailMapPage({super.key, required this.trail, required this.title});

  final Trail trail;
  final String title;

  @override
  State<TrailMapPage> createState() => _TrailMapPageState();
}

class _TrailMapPageState extends State<TrailMapPage> {
  LatLng? _position;
  bool _gpsEnabled = false;
  StreamSubscription<Position>? _sub;
  final _mapController = MapController();

  List<LatLng> get _track => [
        for (final p in widget.trail.points) LatLng(p.lat, p.lng),
      ];

  @override
  void initState() {
    super.initState();
    _initGps();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initGps() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      if (mounted) setState(() => _gpsEnabled = true);
      _sub = Geolocator.getPositionStream().listen((pos) {
        if (!mounted) return;
        setState(() => _position = LatLng(pos.latitude, pos.longitude));
      });
      final last = await Geolocator.getLastKnownPosition();
      if (last != null && mounted) {
        setState(() =>
            _position = LatLng(last.latitude, last.longitude));
      }
    } catch (_) {
      // Sin GPS el mapa igual sirve: track + waypoints visibles.
    }
  }

  LatLngBounds _bounds() {
    final all = [
      ..._track,
      for (final w in widget.trail.waypoints)
        LatLng(w.point.lat, w.point.lng),
      ?_position,
    ];
    final bounds = LatLngBounds.fromPoints(all);
    // Un solo punto → bounds degenerado; lo ensancha un poco.
    return bounds.northEast == bounds.southWest
        ? LatLngBounds(
            LatLng(bounds.south - 0.01, bounds.west - 0.01),
            LatLng(bounds.north + 0.01, bounds.east + 0.01))
        : bounds;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final lang = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_gpsEnabled && _position != null)
            IconButton(
              icon: const Icon(Icons.my_location),
              tooltip: l10n.trailCenterGps,
              onPressed: () => _mapController.move(_position!, 15),
            ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCameraFit: CameraFit.bounds(
            bounds: _bounds(),
            padding: const EdgeInsets.all(48),
          ),
          // Zoom acotado: a zoom >~20 flutter_map repite el polyline
          // por cada "mundo" proyectado y supera su guardia de 30
          // iteraciones (exception en paint). 18 basta para un sendero.
          minZoom: 10,
          maxZoom: 18,
          interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all),
        ),
        children: [
          // Fondo neutro — queda visible si los tiles no cargan
          // (sin señal en el sendero el track se ve igual).
          Container(color: const Color(0xFFE8EEE4)),
          // OpenTopoMap (gratis, OSM): pensado para senderismo —
          // trails, curvas de nivel y refugios. En producción este
          // layer apunta al MBTiles local pre-descargado en el hotel.
          TileLayer(
            urlTemplate:
                'https://tile.opentopomap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.viravira.guestApp',
            // Tiles que fallan → muestra el fondo neutro, no error.
            errorTileCallback: (tile, error, stackTrace) {},
          ),
          const RichAttributionWidget(
            alignment: AttributionAlignment.bottomLeft,
            attributions: [
              TextSourceAttribution(
                  '© OpenTopoMap · © OpenStreetMap contributors'),
            ],
          ),
          if (_track.isNotEmpty)
            PolylineLayer(polylines: [
              Polyline(
                points: _track,
                strokeWidth: 4,
                color: VvColors.primary,
                borderStrokeWidth: 1.5,
                borderColor: VvColors.onPrimary,
              ),
            ]),
          MarkerLayer(markers: [
            for (final w in widget.trail.waypoints)
              Marker(
                point: LatLng(w.point.lat, w.point.lng),
                width: 96,
                height: 64,
                child: _WaypointMarker(
                  type: w.type,
                  label: w.name.of(lang),
                ),
              ),
          ]),
          if (_position != null)
            CircleLayer(circles: [
              CircleMarker(
                point: _position!,
                radius: 10,
                color: Colors.blue.withValues(alpha: 0.25),
                borderColor: Colors.blue,
                borderStrokeWidth: 2,
                useRadiusInMeter: false,
              ),
              CircleMarker(
                point: _position!,
                radius: 5,
                color: Colors.blue,
                useRadiusInMeter: false,
              ),
            ]),
        ],
          ),
          // Brújula — orienta el mapa mientras no hay mapa base.
          const Positioned(
            top: VvSpacing.md,
            right: VvSpacing.md,
            child: _Compass(),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(VvSpacing.md),
          child: Text(
            _gpsEnabled
                ? (_position == null
                    ? l10n.trailGpsSearching
                    : l10n.trailGpsOn)
                : l10n.trailGpsOff,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _WaypointMarker extends StatelessWidget {
  const _WaypointMarker({required this.type, required this.label});

  final TrailWaypointType type;
  final String label;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (type) {
      TrailWaypointType.start => (Icons.flag_outlined, VvColors.success),
      TrailWaypointType.finish => (Icons.flag, VvColors.accent),
      TrailWaypointType.rest =>
        (Icons.local_cafe_outlined, VvColors.primary),
      TrailWaypointType.viewpoint =>
        (Icons.photo_camera_outlined, VvColors.primary),
      TrailWaypointType.water =>
        (Icons.water_drop_outlined, Colors.lightBlue),
      TrailWaypointType.danger =>
        (Icons.warning_amber_outlined, VvColors.error),
      TrailWaypointType.checkpoint =>
        (Icons.qr_code_2, VvColors.primary),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
          ),
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 14, color: Colors.white),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10, height: 1.1,
              fontWeight: FontWeight.w600,
              color: VvColors.text,
              shadows: [Shadow(color: Colors.white, blurRadius: 4)]),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// Brújula simple — el mapa no rota, así que siempre apunta arriba.
class _Compass extends StatelessWidget {
  const _Compass();

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          shape: BoxShape.circle,
          boxShadow: const [
            BoxShadow(blurRadius: 4, color: Colors.black26),
          ],
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.navigation, size: 16, color: VvColors.primary),
            Text('N',
                style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: VvColors.text)),
          ],
        ),
      );
}
