import 'package:equatable/equatable.dart';

/// Tramo 0 · Check-in del staff: catálogos fijos de Activity Planning y
/// lectura de pasaporte (MRZ). Puro Dart — sin plugins de cámara/OCR.

enum FitnessLevel { active, medium, beginner }

enum OutdoorExperience { professional, medium, beginner }

/// Restricciones alimentarias (Activity Planning 1 de 3). Se guardan
/// por clave ([name]) en `GuestProfile.foodRestrictions`; [other]
/// exige detalle en `foodRestrictionsOther`.
enum FoodRestriction {
  vegetarian,
  vegan,
  glutenFree,
  lactoseFree,
  allergies,
  noAlcohol,
  other,
}

/// Intereses del huésped (Activity Planning 2 de 3). Notas de Carlos
/// (23-nov): «Actividades de nieve» reemplaza randonee y raquetas; se
/// agrega «Experiencia cultural». Se guardan por clave ([name]).
enum GuestInterest {
  trekking,
  horseRiding,
  hotSprings,
  kayak,
  rafting,
  floating,
  bike,
  standUpPaddle,
  fishing,
  canopy,
  snowActivities,
  culturalExperience,
  haciendaCheeseTour,
  puconTour,
  villarricaVolcanoAscent,
  helicopter,
}

/// Datos leídos de la zona MRZ de un pasaporte (formato TD3, ICAO 9303).
final class PassportData extends Equatable {
  const PassportData({
    required this.documentNumber,
    required this.surname,
    required this.givenNames,
    required this.nationality,
    this.issuingCountry = '',
    this.birthDate,
    this.expiryDate,
    this.sex = '',
  });

  final String documentNumber;
  final String surname;
  final String givenNames;

  /// ISO 3166 alfa-3 (USA, CHL, DEU…).
  final String nationality;
  final String issuingCountry;
  final DateTime? birthDate;
  final DateTime? expiryDate;
  final String sex;

  String get fullName =>
      [givenNames, surname].where((p) => p.trim().isNotEmpty).join(' ');

  @override
  List<Object?> get props => [
    documentNumber,
    surname,
    givenNames,
    nationality,
    issuingCountry,
    birthDate,
    expiryDate,
    sex,
  ];
}

/// Parser tolerante de MRZ TD3 (2 líneas × 44) a partir de texto OCR.
/// Normaliza ruido típico del OCR («, espacios, minúsculas) y valida
/// los dígitos de control de número de documento, nacimiento y
/// vencimiento — si no cuadran, devuelve null para reintentar.
abstract final class MrzParser {
  static PassportData? parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map(_normalize)
        .where((l) => l.length >= 30)
        .toList();
    for (var i = 0; i < lines.length - 1; i++) {
      final l1 = lines[i];
      if (!l1.startsWith('P')) continue;
      final l2 = lines[i + 1];
      final parsed = _parseTd3(_fit(l1), _fit(l2));
      if (parsed != null) return parsed;
    }
    return null;
  }

  static String _normalize(String l) => l
      .toUpperCase()
      .replaceAll(RegExp(r'\s'), '')
      .replaceAll(RegExp(r'[«‹]'), '<')
      .replaceAll(RegExp(r'[^A-Z0-9<]'), '');

  static String _fit(String l) =>
      l.length >= 44 ? l.substring(0, 44) : l.padRight(44, '<');

  static PassportData? _parseTd3(String l1, String l2) {
    final docNumber = l2.substring(0, 9);
    final birth = l2.substring(13, 19);
    final expiry = l2.substring(21, 27);
    if (!_checks(docNumber, l2[9]) ||
        !_checks(birth, l2[19]) ||
        !_checks(expiry, l2[27])) {
      return null;
    }
    final names = l1.substring(5).split('<<');
    final surname = _clean(names.first);
    final given = names.length > 1 ? _clean(names.sublist(1).join(' ')) : '';
    if (surname.isEmpty) return null;
    return PassportData(
      documentNumber: docNumber.replaceAll('<', ''),
      surname: _title(surname),
      givenNames: _title(given),
      nationality: l2.substring(10, 13).replaceAll('<', ''),
      issuingCountry: l1.substring(2, 5).replaceAll('<', ''),
      birthDate: _date(birth, pastOnly: true),
      expiryDate: _date(expiry, pastOnly: false),
      sex: l2[20] == '<' ? '' : l2[20],
    );
  }

  static String _clean(String s) =>
      s.replaceAll('<', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _title(String s) => s
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0] + w.substring(1).toLowerCase())
      .join(' ');

  static DateTime? _date(String yymmdd, {required bool pastOnly}) {
    final n = int.tryParse(yymmdd);
    if (n == null) return null;
    final yy = n ~/ 10000, mm = (n ~/ 100) % 100, dd = n % 100;
    if (mm < 1 || mm > 12 || dd < 1 || dd > 31) return null;
    final nowYY = DateTime.now().year % 100;
    final century = pastOnly
        ? (yy > nowYY ? 1900 : 2000)
        : (yy < 70 ? 2000 : 1900);
    return DateTime(century + yy, mm, dd);
  }

  static bool _checks(String field, String digit) =>
      int.tryParse(digit) == checkDigit(field);

  /// Dígito de control ICAO 9303 (pesos 7-3-1).
  static int checkDigit(String field) {
    const weights = [7, 3, 1];
    var sum = 0;
    for (var i = 0; i < field.length; i++) {
      final c = field.codeUnitAt(i);
      final v = switch (c) {
        >= 48 && <= 57 => c - 48,
        >= 65 && <= 90 => c - 55,
        _ => 0,
      };
      sum += v * weights[i % 3];
    }
    return sum % 10;
  }
}
