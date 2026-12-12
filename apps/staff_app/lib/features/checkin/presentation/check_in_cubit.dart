import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Reserva encontrada + pasaportes leídos por índice de huésped
/// (0 = titular). Viaja de 0.1 (escaneo) a 0.2 (coincidencia).
final class CheckInDraft {
  const CheckInDraft(this.stay, this.scanned);

  final Stay stay;
  final Map<int, PassportData> scanned;
}

final class CheckInScanState {
  const CheckInScanState({
    this.stay,
    this.scanned = const {},
    this.scanning = true,
    this.searching = false,
    this.notice,
    this.notFound,
  });

  final Stay? stay;
  final Map<int, PassportData> scanned;

  /// La cámara busca un pasaporte (se pausa tras cada lectura).
  final bool scanning;
  final bool searching;
  final String? notice;

  /// Pasaporte leído sin reserva en el hotel → registro manual.
  final PassportData? notFound;

  int get guestCount => stay?.allGuests.length ?? 0;
  int get validatedCount => scanned.length;
  int get pendingCount => guestCount - validatedCount;

  /// Solo se continúa con todos los huéspedes de la reserva validados.
  bool get allScanned =>
      stay != null && guestCount > 0 && validatedCount >= guestCount;

  CheckInScanState copyWith({
    Stay? stay,
    Map<int, PassportData>? scanned,
    bool? scanning,
    bool? searching,
    String? notice,
    PassportData? notFound,
  }) => CheckInScanState(
    stay: stay ?? this.stay,
    scanned: scanned ?? this.scanned,
    scanning: scanning ?? this.scanning,
    searching: searching ?? this.searching,
    notice: notice,
    notFound: notFound,
  );
}

/// Tramo 0 · 0.1: un pasaporte por huésped. El primero ubica la
/// reserva; los siguientes se asignan al huésped que coincide.
class CheckInScanCubit extends Cubit<CheckInScanState> {
  CheckInScanCubit(this._find, this.hotelId, [this._reservation])
    : super(CheckInScanState(stay: _reservation));

  final FindReservationByPassport _find;
  final String hotelId;
  final Stay? _reservation;

  Future<void> onPassport(PassportData passport) async {
    if (!state.scanning || state.searching) return;
    final stay = state.stay;
    if (stay == null) {
      emit(state.copyWith(scanning: false, searching: true));
      final result = await _find(hotelId, passport);
      switch (result) {
        case Ok(:final value):
          final i = matchPassportToGuest(value, passport) ?? 0;
          emit(
            CheckInScanState(
              stay: value,
              scanned: {i: passport},
              scanning: false,
            ),
          );
        case Err(failure: NotFoundFailure()):
          emit(CheckInScanState(scanning: false, notFound: passport));
        case Err(:final failure):
          emit(
            CheckInScanState(
              scanning: false,
              notice: 'No se pudo buscar la reserva (${failure.runtimeType})',
            ),
          );
      }
      return;
    }
    final doc = passport.documentNumber;
    final repeated = state.scanned.values.any(
      (p) => doc.isNotEmpty && p.documentNumber == doc,
    );
    final i = matchPassportToGuest(stay, passport) ?? _nextUnnamedPending(stay);
    if (repeated || (i != null && state.scanned.containsKey(i))) {
      emit(
        state.copyWith(
          scanning: false,
          notice: '${passportLabel(passport)} ya fue validado',
        ),
      );
      return;
    }
    if (i == null) {
      emit(
        state.copyWith(
          scanning: false,
          notice:
              '${passportLabel(passport)} no figura en la reserva '
              '${stay.reservationCode}',
        ),
      );
      return;
    }
    final scanned = {...state.scanned, i: passport};
    emit(
      state.copyWith(
        scanned: scanned,
        scanning: false,
        notice:
            '${_name(stay, i, passport)} validado '
            '(${scanned.length} de ${stay.allGuests.length})',
      ),
    );
  }

  String _name(Stay stay, int i, PassportData p) =>
      stay.allGuests[i].fullName.trim().isNotEmpty
      ? stay.allGuests[i].fullName
      : passportLabel(p);

  int? _nextUnnamedPending(Stay stay) {
    for (final (i, g) in stay.allGuests.indexed) {
      if (!state.scanned.containsKey(i) && g.fullName.trim().isEmpty) {
        return i;
      }
    }
    return null;
  }

  void scanNext() => emit(state.copyWith(scanning: true));

  void restart() => emit(CheckInScanState(stay: _reservation));
}

/// Nombre del pasaporte o, si se ingresó solo el número, el número.
String passportLabel(PassportData p) =>
    p.fullName.trim().isNotEmpty ? p.fullName : 'Pasaporte ${p.documentNumber}';
