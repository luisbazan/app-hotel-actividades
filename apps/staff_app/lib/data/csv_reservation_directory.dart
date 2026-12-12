import 'package:core/core.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Reservas de demo desde un CSV: un Google Sheet publicado en la web
/// (`--dart-define=RESERVATIONS_CSV_URL=…`) o, sin URL, el CSV de
/// ejemplo del bundle. Se reemplazará por el adaptador de la API real
/// detrás del mismo puerto [ReservationDirectory].
class CsvReservationDirectory implements ReservationDirectory {
  CsvReservationDirectory({
    String url = const String.fromEnvironment(
      'RESERVATIONS_CSV_URL',
      defaultValue: _demoSheet,
    ),
    this.asset = 'assets/demo/reservas_demo.csv',
    this.ttl = const Duration(minutes: 1),
  }) : url = csvDownloadUrl(url);

  /// Google Sheet de demo compartido («cualquiera con el enlace»).
  static const _demoSheet =
      'https://docs.google.com/spreadsheets/d/1Hn7A_9ooUXlgwauIRpeNOInZiYCKh5OyaogFEW2Xmvo/edit?usp=sharing';

  final String url;
  final String asset;

  /// Las ediciones del Sheet se ven tras este tiempo (Google además
  /// cachea la versión publicada unos minutos).
  final Duration ttl;

  String? _csv;
  DateTime? _loadedAt;

  bool get usesSheet => url.isNotEmpty;

  @override
  Future<Result<List<Stay>>> reservations(
    String hotelId, {
    bool refresh = false,
  }) async {
    try {
      final fresh =
          !refresh &&
          _loadedAt != null &&
          DateTime.now().difference(_loadedAt!) < ttl;
      if (!fresh || _csv == null) {
        _csv = usesSheet
            ? await _download()
            : await rootBundle.loadString(asset);
        _loadedAt = DateTime.now();
      }
      return Ok(parseReservationsCsv(_csv!, hotelId: hotelId));
    } on Object catch (e) {
      if (_csv != null) {
        return Ok(parseReservationsCsv(_csv!, hotelId: hotelId));
      }
      return Err(NetworkFailure('No se pudo leer la hoja de reservas: $e'));
    }
  }

  Future<String> _download() async {
    final res = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw Exception('HTTP ${res.statusCode}');
    }
    final body = res.body;
    if (body.trimLeft().startsWith('<')) {
      throw Exception('la URL no es un CSV publicado');
    }
    return body;
  }
}

/// Acepta el link «Compartir» de un CSV en Drive o de un Google Sheet y
/// devuelve la URL de descarga directa en CSV.
String csvDownloadUrl(String url) {
  final file = RegExp(r'drive\.google\.com/file/d/([\w-]+)').firstMatch(url);
  if (file != null) {
    return 'https://drive.google.com/uc?export=download&id=${file[1]}';
  }
  final sheet = RegExp(
    r'docs\.google\.com/spreadsheets/d/([\w-]+)',
  ).firstMatch(url);
  if (sheet != null && !url.contains('output=csv') && !url.contains('/pub')) {
    // Sin gid se exporta la primera pestaña (su gid no siempre es 0).
    final gid = RegExp(r'gid=(\d+)').firstMatch(url)?[1];
    return 'https://docs.google.com/spreadsheets/d/${sheet[1]}'
        '/export?format=csv${gid == null ? '' : '&gid=$gid'}';
  }
  return url;
}
