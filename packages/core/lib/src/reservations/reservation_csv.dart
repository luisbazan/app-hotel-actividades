import '../entities/stay.dart';

/// Lee reservas desde un CSV con una fila por huésped (plantilla
/// «reservas_demo»: Google Sheet publicado como CSV). Las columnas se
/// reconocen por nombre, sin importar orden, mayúsculas ni tildes.
/// Devuelve estadías aún no creadas en el sistema (`id` vacío).
List<Stay> parseReservationsCsv(String csv, {required String hotelId}) {
  final rows = parseCsv(csv);
  if (rows.isEmpty) return const [];
  final header = [for (final h in rows.first) _key(h)];
  int col(List<String> names) {
    for (final n in names) {
      final i = header.indexOf(n);
      if (i >= 0) return i;
    }
    return -1;
  }

  final cCode = col(['reserva', 'codigo_reserva', 'reservation']);
  final cRoom = col(['habitacion', 'room']);
  final cIn = col(['check_in', 'llegada']);
  final cOut = col(['check_out', 'salida']);
  final cProgram = col(['programa', 'program']);
  final cAgency = col(['agencia', 'agency']);
  final cNotes = col(['notas_agencia', 'preferencias_agencia']);
  final cHolder = col(['titular']);
  final cGiven = col(['nombres', 'nombre']);
  final cSurname = col(['apellidos', 'apellido']);
  final cDoc = col(['pasaporte', 'documento', 'n_pasaporte']);
  final cNat = col(['nacionalidad']);
  final cEmail = col(['email', 'correo']);
  final cPhone = col(['telefono']);
  final cLang = col(['idioma']);
  if (cCode < 0) return const [];

  final byCode = <String, List<List<String>>>{};
  for (final r in rows.skip(1)) {
    String at(int i) => i >= 0 && i < r.length ? r[i].trim() : '';
    final code = at(cCode);
    if (code.isEmpty) continue;
    byCode.putIfAbsent(code, () => []).add(r);
  }

  final stays = <Stay>[];
  for (final MapEntry(key: code, value: guestRows) in byCode.entries) {
    String at(List<String> r, int i) =>
        i >= 0 && i < r.length ? r[i].trim() : '';
    String first(int i) => guestRows
        .map((r) => at(r, i))
        .firstWhere((v) => v.isNotEmpty, orElse: () => '');

    final checkIn = parseSheetDate(first(cIn));
    final checkOut = parseSheetDate(first(cOut));
    if (checkIn == null || checkOut == null) continue;

    final ordered = [...guestRows]
      ..sort((a, b) {
        int rank(List<String> r) => _isYes(at(r, cHolder)) ? 0 : 1;
        return rank(a).compareTo(rank(b));
      });
    final guests = [
      for (final (i, r) in ordered.indexed)
        Guest(
          id: '$code-${i + 1}',
          fullName: [
            at(r, cGiven),
            at(r, cSurname),
          ].where((s) => s.isNotEmpty).join(' '),
          documentId: at(r, cDoc).toUpperCase().replaceAll(' ', ''),
          email: at(r, cEmail).isEmpty ? null : at(r, cEmail),
          phone: at(r, cPhone).isEmpty ? null : at(r, cPhone),
          preferredLanguage: at(r, cLang).isEmpty
              ? 'es'
              : at(r, cLang).toLowerCase(),
          nationality: at(r, cNat).isEmpty ? null : at(r, cNat).toUpperCase(),
          surname: at(r, cSurname).isEmpty ? null : at(r, cSurname),
        ),
    ];
    stays.add(
      Stay(
        id: '',
        hotelId: hotelId,
        reservationCode: code,
        roomNumber: first(cRoom).isEmpty ? null : first(cRoom),
        guest: guests.first,
        companions: guests.sublist(1),
        checkIn: checkIn,
        checkOut: checkOut,
        program: first(cProgram).isEmpty ? null : first(cProgram),
        agency: first(cAgency).isEmpty ? null : first(cAgency),
        agencyNotes: first(cNotes),
      ),
    );
  }
  return stays;
}

/// `2026-11-24`, `24/11/2026` o `24-11-2026`.
DateTime? parseSheetDate(String s) {
  final v = s.trim();
  final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(v);
  if (iso != null) {
    return DateTime(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
  }
  final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})').firstMatch(v);
  if (dmy != null) {
    return DateTime(int.parse(dmy[3]!), int.parse(dmy[2]!), int.parse(dmy[1]!));
  }
  return null;
}

/// CSV RFC 4180 (comillas, comas y saltos de línea dentro de campos).
List<List<String>> parseCsv(String input) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  final s = input.startsWith('\uFEFF') ? input.substring(1) : input;
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < s.length && s[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      row.add(field.toString());
      field.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < s.length && s[i + 1] == '\n') i++;
      row.add(field.toString());
      field.clear();
      if (row.any((f) => f.trim().isNotEmpty)) rows.add(row);
      row = <String>[];
    } else {
      field.write(c);
    }
  }
  row.add(field.toString());
  if (row.any((f) => f.trim().isNotEmpty)) rows.add(row);
  return rows;
}

bool _isYes(String v) =>
    const {'si', 'sí', 'yes', 'x', '1', 'true'}.contains(v.toLowerCase());

String _key(String h) {
  const from = 'áéíóúüñ';
  const to = 'aeiouun';
  var k = h.trim().toLowerCase();
  for (var i = 0; i < from.length; i++) {
    k = k.replaceAll(from[i], to[i]);
  }
  return k
      .replaceAll(RegExp(r'[°º.]'), '')
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
}
