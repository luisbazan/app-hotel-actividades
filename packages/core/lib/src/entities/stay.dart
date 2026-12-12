import 'package:equatable/equatable.dart';

import 'check_in.dart';

enum StayStatus { pending, checkedIn, checkedOut }

final class Guest extends Equatable {
  const Guest({
    required this.id,
    required this.fullName,
    required this.documentId,
    this.email,
    this.phone,
    this.preferredLanguage = 'es',
    this.nationality,
    this.surname,
  });

  final String id;
  final String fullName;
  final String documentId;
  final String? email;
  final String? phone;
  final String preferredLanguage;

  /// Código ISO 3166 alfa-3 leído del pasaporte (MRZ), p. ej. `USA`.
  final String? nationality;

  /// Apellidos tal como vienen en la hoja de reservas.
  final String? surname;

  String get firstName => fullName.trim().split(' ').first;

  @override
  List<Object?> get props => [
    id,
    fullName,
    documentId,
    email,
    phone,
    preferredLanguage,
    nationality,
    surname,
  ];
}

final class EmergencyContact extends Equatable {
  const EmergencyContact({
    required this.name,
    required this.phone,
    this.relationship = '',
  });

  final String name;
  final String phone;
  final String relationship;

  @override
  List<Object?> get props => [name, phone, relationship];
}

/// Perfil del huésped registrado por recepción (alergias, gustos, médico).
final class GuestProfile extends Equatable {
  const GuestProfile({
    this.allergies = const [],
    this.foodRestrictions = const [],
    this.preferences = const [],
    this.emergencyContact,
    this.medicalConditions = const [],
    this.medicalNotes = '',
    this.notes = '',
    this.physicalRestrictions = '',
    this.medicalRestrictions = '',
    this.foodRestrictionsOther = '',
    this.fitnessLevel,
    this.outdoorExperience,
    this.interests = const [],
    this.updatedAt,
    this.updatedBy = '',
  });

  final List<String> allergies;
  final List<String> foodRestrictions;
  final List<String> preferences;
  final EmergencyContact? emergencyContact;

  /// Enfermedades/condiciones relevantes para actividades físicas
  /// (asma, cardiopatía, diabetes…). Confidencial como medicalNotes.
  final List<String> medicalConditions;

  /// Solo visible para staff autorizado (RNF-5).
  final String medicalNotes;
  final String notes;

  /// Activity Planning · Seguridad (Tramo 0, pantalla 0.3).
  /// Texto libre: "lesión de rodilla, vértigo".
  final String physicalRestrictions;

  /// Texto libre: "asma, medicamentos". Confidencial (RNF-5).
  final String medicalRestrictions;

  /// Detalle cuando [foodRestrictions] incluye [FoodRestriction.other].
  final String foodRestrictionsOther;
  final FitnessLevel? fitnessLevel;
  final OutdoorExperience? outdoorExperience;

  /// Claves de [GuestInterest] marcadas en Activity Planning 2 de 3.
  final List<String> interests;
  final DateTime? updatedAt;
  final String updatedBy;

  GuestProfile copyWith({
    List<String>? allergies,
    List<String>? foodRestrictions,
    List<String>? preferences,
    EmergencyContact? emergencyContact,
    List<String>? medicalConditions,
    String? medicalNotes,
    String? notes,
    String? physicalRestrictions,
    String? medicalRestrictions,
    String? foodRestrictionsOther,
    FitnessLevel? fitnessLevel,
    OutdoorExperience? outdoorExperience,
    List<String>? interests,
    String? updatedBy,
  }) => GuestProfile(
    allergies: allergies ?? this.allergies,
    foodRestrictions: foodRestrictions ?? this.foodRestrictions,
    preferences: preferences ?? this.preferences,
    emergencyContact: emergencyContact ?? this.emergencyContact,
    medicalConditions: medicalConditions ?? this.medicalConditions,
    medicalNotes: medicalNotes ?? this.medicalNotes,
    notes: notes ?? this.notes,
    physicalRestrictions: physicalRestrictions ?? this.physicalRestrictions,
    medicalRestrictions: medicalRestrictions ?? this.medicalRestrictions,
    foodRestrictionsOther: foodRestrictionsOther ?? this.foodRestrictionsOther,
    fitnessLevel: fitnessLevel ?? this.fitnessLevel,
    outdoorExperience: outdoorExperience ?? this.outdoorExperience,
    interests: interests ?? this.interests,
    updatedAt: updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
  );

  @override
  List<Object?> get props => [
    allergies,
    foodRestrictions,
    preferences,
    emergencyContact,
    medicalConditions,
    medicalNotes,
    notes,
    physicalRestrictions,
    medicalRestrictions,
    foodRestrictionsOther,
    fitnessLevel,
    outdoorExperience,
    interests,
    updatedAt,
    updatedBy,
  ];
}

/// Recepción entrega la ficha (Activity Planning) a los guías: a la
/// bandeja común ([guideId] nulo, la toma el primer guía libre) o a
/// un guía concreto.
final class PlanningHandoff extends Equatable {
  const PlanningHandoff({
    this.guideId,
    this.guideName,
    required this.sentBy,
    this.sentAt,
    this.takenAt,
    this.step = 0,
    this.doneAt,
    this.access,
  });

  final String? guideId;
  final String? guideName;
  final String sentBy;
  final DateTime? sentAt;

  /// El guía la tomó de la bandeja (nulo si recepción se la asignó).
  final DateTime? takenAt;

  /// Pasos de Activity Planning completados (0–3).
  final int step;

  /// Check-in completo: plan listo y acceso entregado.
  final DateTime? doneAt;

  /// Acceso entregado: [roomAccess] o [guestAccess].
  final String? access;

  static const roomAccess = 'room';
  static const guestAccess = 'guest';

  bool get inInbox => guideId == null;
  bool get isDone => doneAt != null;

  @override
  List<Object?> get props => [
    guideId,
    guideName,
    sentBy,
    sentAt,
    takenAt,
    step,
    doneAt,
    access,
  ];
}

final class Stay extends Equatable {
  const Stay({
    required this.id,
    required this.hotelId,
    required this.reservationCode,
    required this.guest,
    required this.checkIn,
    required this.checkOut,
    this.roomNumber,
    this.status = StayStatus.pending,
    this.profile = const GuestProfile(),
    this.guestProfiles = const {},
    this.linkedGuestCount = 0,
    this.linkedGuestIds = const {},
    this.companions = const [],
    this.program,
    this.agency,
    this.agencyNotes = '',
    this.waiverSignedAt,
    this.handoff,
  });

  final String id;
  final String hotelId;
  final String reservationCode;
  final String? roomNumber;
  final Guest guest;
  final DateTime checkIn;
  final DateTime checkOut;
  final StayStatus status;

  /// Ficha común del grupo («Todos» en Activity Planning). Reservas
  /// anteriores a las fichas por huésped solo tienen esta.
  final GuestProfile profile;

  /// Fichas personalizadas por huésped (clave = [Guest.id]). Quien no
  /// tiene entrada usa [profile].
  final Map<String, GuestProfile> guestProfiles;

  /// Dispositivos que canjearon el QR de registro (linkedGuests).
  /// 0 = el huésped aún no abre la app — recepción puede recordarle.
  final int linkedGuestCount;

  /// Huéspedes ([Guest.id]) que ya abrieron la app con su QR.
  final Set<String> linkedGuestIds;

  /// Acompañantes de la misma reserva (Huésped 2…N). [guest] es el
  /// titular.
  final List<Guest> companions;

  /// Programa contratado y agencia/operador que envía la reserva.
  final String? program;
  final String? agency;

  /// Preferencias que informó la agencia — recepción las confirma con
  /// el huésped ("vegetariana (Jan) · interés en trekking y termas").
  final String agencyNotes;

  /// Momento en que el huésped firmó el documento de responsabilidad
  /// (Activity Planning 3 de 3). Requisito para generar su QR.
  final DateTime? waiverSignedAt;

  bool get waiverSigned => waiverSignedAt != null;

  /// A quién entregó recepción la ficha; nulo si aún no se envía.
  final PlanningHandoff? handoff;

  List<Guest> get allGuests => [guest, ...companions];

  Guest? guestById(String guestId) {
    for (final g in allGuests) {
      if (g.id == guestId) return g;
    }
    return null;
  }

  GuestProfile profileFor(String guestId) => guestProfiles[guestId] ?? profile;

  bool isCustomized(String guestId) => guestProfiles.containsKey(guestId);

  bool isLinked(String guestId) => linkedGuestIds.contains(guestId);

  /// Fichas efectivas de todos los huéspedes (titular primero).
  List<GuestProfile> get profiles => [
    for (final g in allGuests) profileFor(g.id),
  ];

  /// "Sarah y Jan Miller" / "Sarah Miller, Jan Miller y Tom Miller".
  String get guestNames => joinGuestNames(allGuests);

  /// Noches de la estadía (mín. 1 si las fechas coinciden).
  int get nights {
    final a = DateTime(checkIn.year, checkIn.month, checkIn.day);
    final b = DateTime(checkOut.year, checkOut.month, checkOut.day);
    final n = b.difference(a).inDays;
    return n < 1 ? 1 : n;
  }

  /// Días calendario de la estadía (check-in → check-out inclusive).
  List<DateTime> get days => [
    for (var i = 0; i <= nights; i++)
      DateTime(checkIn.year, checkIn.month, checkIn.day + i),
  ];

  bool get isActive => status == StayStatus.checkedIn;

  @override
  List<Object?> get props => [
    id,
    hotelId,
    reservationCode,
    roomNumber,
    guest,
    checkIn,
    checkOut,
    status,
    profile,
    guestProfiles,
    linkedGuestCount,
    linkedGuestIds,
    companions,
    program,
    agency,
    agencyNotes,
    waiverSignedAt,
    handoff,
  ];
}

/// Une nombres compartiendo apellido: "Sarah y Jan Miller".
String joinGuestNames(List<Guest> guests) {
  final names = guests
      .map((g) => g.fullName.trim())
      .where((n) => n.isNotEmpty)
      .toList();
  if (names.isEmpty) return '';
  if (names.length == 1) return names.first;
  String last(String n) => n.split(' ').last;
  final surname = last(names.first);
  final shared = names.every((n) => n.contains(' ') && last(n) == surname);
  final parts = shared
      ? names.map((n) => n.substring(0, n.lastIndexOf(' '))).toList()
      : names;
  final joined =
      '${parts.sublist(0, parts.length - 1).join(', ')} y ${parts.last}';
  return shared ? '$joined $surname' : joined;
}

/// Resumen para listados de búsqueda en staff app.
final class StaySummary extends Equatable {
  const StaySummary({
    required this.stayId,
    required this.guestName,
    required this.reservationCode,
    this.roomNumber,
    required this.status,
    this.linkedGuestCount = 0,
    this.guestCount = 1,
    this.checkIn,
    this.handoff,
  });

  final String stayId;
  final String guestName;
  final String reservationCode;
  final String? roomNumber;
  final StayStatus status;
  final int linkedGuestCount;

  /// Huéspedes de la reserva (titular + acompañantes).
  final int guestCount;

  /// Día de llegada — «Llegadas de hoy» en el inicio de recepción.
  final DateTime? checkIn;

  final PlanningHandoff? handoff;

  @override
  List<Object?> get props => [
    stayId,
    guestName,
    reservationCode,
    roomNumber,
    status,
    linkedGuestCount,
    guestCount,
    checkIn,
    handoff,
  ];
}

/// Recepción trabaja por habitación: filtra por número de habitación,
/// nombre de cualquier huésped o código de reserva, y ordena por
/// habitación (natural: 2 < 10 < 10202; sin habitación al final).
List<StaySummary> filterStaysByRoomOrGuest(
  List<StaySummary> stays,
  String query,
) {
  final q = query.trim().toLowerCase();
  final out = q.isEmpty
      ? [...stays]
      : [
          for (final s in stays)
            if ((s.roomNumber?.toLowerCase().contains(q) ?? false) ||
                s.guestName.toLowerCase().contains(q) ||
                s.reservationCode.toLowerCase().contains(q))
              s,
        ];
  int? num(String? r) =>
      int.tryParse(RegExp(r'\d+').stringMatch(r ?? '') ?? '');
  return out..sort((a, b) {
    if (q.isNotEmpty) {
      final ea = a.roomNumber?.toLowerCase() == q ? 0 : 1;
      final eb = b.roomNumber?.toLowerCase() == q ? 0 : 1;
      if (ea != eb) return ea.compareTo(eb);
    }
    final na = num(a.roomNumber), nb = num(b.roomNumber);
    if (na == null || nb == null) {
      if (na != nb) return na == null ? 1 : -1;
      return (a.roomNumber ?? '').compareTo(b.roomNumber ?? '');
    }
    return na != nb
        ? na.compareTo(nb)
        : (a.roomNumber ?? '').compareTo(b.roomNumber ?? '');
  });
}
