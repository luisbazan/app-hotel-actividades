import 'package:equatable/equatable.dart';

enum StayStatus { pending, checkedIn, checkedOut }

final class Guest extends Equatable {
  const Guest({
    required this.id,
    required this.fullName,
    required this.documentId,
    this.email,
    this.phone,
    this.preferredLanguage = 'es',
  });

  final String id;
  final String fullName;
  final String documentId;
  final String? email;
  final String? phone;
  final String preferredLanguage;

  String get firstName => fullName.trim().split(' ').first;

  @override
  List<Object?> get props =>
      [id, fullName, documentId, email, phone, preferredLanguage];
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
    this.medicalNotes = '',
    this.notes = '',
    this.updatedAt,
    this.updatedBy = '',
  });

  final List<String> allergies;
  final List<String> foodRestrictions;
  final List<String> preferences;
  final EmergencyContact? emergencyContact;

  /// Solo visible para staff autorizado (RNF-5).
  final String medicalNotes;
  final String notes;
  final DateTime? updatedAt;
  final String updatedBy;

  @override
  List<Object?> get props => [
        allergies,
        foodRestrictions,
        preferences,
        emergencyContact,
        medicalNotes,
        notes,
        updatedAt,
        updatedBy,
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
  });

  final String id;
  final String hotelId;
  final String reservationCode;
  final String? roomNumber;
  final Guest guest;
  final DateTime checkIn;
  final DateTime checkOut;
  final StayStatus status;
  final GuestProfile profile;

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
      ];
}

/// Resumen para listados de búsqueda en staff app.
final class StaySummary extends Equatable {
  const StaySummary({
    required this.stayId,
    required this.guestName,
    required this.reservationCode,
    this.roomNumber,
    required this.status,
  });

  final String stayId;
  final String guestName;
  final String reservationCode;
  final String? roomNumber;
  final StayStatus status;

  @override
  List<Object?> get props =>
      [stayId, guestName, reservationCode, roomNumber, status];
}
