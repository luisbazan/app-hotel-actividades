import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../injection.dart';

sealed class StayDetailState {
  const StayDetailState();
}

final class StayDetailLoading extends StayDetailState {
  const StayDetailLoading();
}

final class StayDetailReady extends StayDetailState {
  const StayDetailReady(this.stay,
      {this.saving = false, this.notice, this.token});

  final Stay stay;

  /// Operación en curso (guardar perfil, check-in, generar QR).
  final bool saving;
  final String? notice;
  final LinkToken? token;
}

final class StayDetailFailure extends StayDetailState {
  const StayDetailFailure(this.failure);
  final Failure failure;
}

/// Ficha del huésped en recepción: perfil → check-in → QR (RF-S2/S3/S4).
class StayDetailCubit extends Cubit<StayDetailState> {
  StayDetailCubit(
    this._stays,
    this._saveProfile,
    this._checkIn,
    this._generateToken,
    this._holder,
    this.stayId,
  ) : super(const StayDetailLoading());

  final SearchStays _stays;
  final SaveGuestProfile _saveProfile;
  final CheckInGuest _checkIn;
  final GenerateLinkToken _generateToken;
  final StaffSessionHolder _holder;
  final String stayId;

  Future<void> load() async {
    emit(const StayDetailLoading());
    final result = await _stays.get(stayId);
    emit(result.fold(StayDetailFailure.new, StayDetailReady.new));
  }

  Future<void> saveProfile(GuestProfile profile) async {
    final current = state;
    if (current is! StayDetailReady) return;
    emit(StayDetailReady(current.stay, saving: true));
    final result = await _saveProfile(
      stayId,
      profile.copyWith(updatedBy: _holder.user?.uid ?? ''),
    );
    switch (result) {
      case Ok():
        // Recarga la ficha con el perfil persistido.
        final refreshed = await _stays.get(stayId);
        emit(refreshed.fold(
          StayDetailFailure.new,
          (s) =>
              StayDetailReady(s, notice: 'Perfil guardado'),
        ));
      case Err(:final failure):
        emit(StayDetailReady(current.stay,
            notice: 'Error: ${failure.runtimeType}'));
    }
  }

  Future<void> checkIn() async {
    final current = state;
    if (current is! StayDetailReady) return;
    emit(StayDetailReady(current.stay, saving: true));
    final result = await _checkIn(stayId);
    switch (result) {
      case Ok():
        final refreshed = await _stays.get(stayId);
        emit(refreshed.fold(
          StayDetailFailure.new,
          (s) => StayDetailReady(
              s, notice: 'Check-in realizado'),
        ));
      case Err(:final failure):
        emit(StayDetailReady(current.stay,
            notice: 'Error: ${failure.runtimeType}'));
    }
  }

  /// Genera el token de registro → la página navega a la vista QR.
  Future<void> generateQr() async {
    final current = state;
    if (current is! StayDetailReady) return;
    emit(StayDetailReady(current.stay, saving: true));
    final result = await _generateToken(
        stayId, _holder.user?.uid ?? '');
    switch (result) {
      case Ok(:final value):
        emit(StayDetailReady(current.stay, token: value));
      case Err(:final failure):
        emit(StayDetailReady(current.stay,
            notice: 'Error: ${failure.runtimeType}'));
    }
  }
}
