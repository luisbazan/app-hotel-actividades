import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../injection.dart';

/// Estados de la pantalla de registro (P0, spec 08).
sealed class RegistrationState {
  const RegistrationState();
}

/// Esperando a que el huésped escanee el QR de recepción.
final class RegistrationIdle extends RegistrationState {
  const RegistrationIdle();
}

/// Validando el token escaneado contra el backend.
final class RegistrationRedeeming extends RegistrationState {
  const RegistrationRedeeming();
}

/// Canje exitoso — la app navega a "Hoy".
final class RegistrationSuccess extends RegistrationState {
  const RegistrationSuccess(this.session);
  final GuestSession session;
}

/// QR de la habitación: el huésped elige quién es («¿Quién eres?»).
final class RegistrationChooseGuest extends RegistrationState {
  const RegistrationChooseGuest(this.session, {this.busy = false, this.failed = false});
  final GuestSession session;
  final bool busy;
  final bool failed;
}

/// Token inválido, usado o expirado → error claro + reintentar.
final class RegistrationFailure extends RegistrationState {
  const RegistrationFailure(this.failure);
  final Failure failure;
}

class RegistrationCubit extends Cubit<RegistrationState> {
  RegistrationCubit(this._redeem, this._holder, this._sync, this._choose)
      : super(const RegistrationIdle());

  final RedeemLinkToken _redeem;
  final ChooseGuest _choose;
  final GuestSessionHolder _holder;
  final SyncGuestData _sync;
  bool _locked = false;

  Future<void> onCodeScanned(String rawCode) async {
    if (_locked) return;
    _locked = true;
    emit(const RegistrationRedeeming());
    final result = await _redeem(rawCode.trim());
    if (result case Ok(:final value) when value.needsGuestChoice) {
      emit(RegistrationChooseGuest(value));
      _locked = false;
      return;
    }
    if (result case Ok(:final value)) {
      // La sesión queda disponible para el resto de la app (itinerario,
      // chat, checkpoints) — sin esto TodayPage no tiene stayId.
      _holder.session = value;
      // "Momento hotel": el huésped acaba de registrarse con señal —
      // se descarga su paquete completo para uso offline (RNF-6).
      // En segundo plano: la navegación a /today no espera el sync.
      unawaited(_sync(value));
    }
    emit(result.fold(
      RegistrationFailure.new,
      RegistrationSuccess.new,
    ));
    _locked = false;
  }

  /// «¿Quién eres?» → liga el teléfono al huésped y entra a «Hoy».
  Future<void> choose(Guest guest) async {
    final s = state;
    if (s is! RegistrationChooseGuest || s.busy) return;
    emit(RegistrationChooseGuest(s.session, busy: true));
    final result = await _choose(s.session, guest);
    switch (result) {
      case Ok(:final value):
        _holder.session = value;
        unawaited(_sync(value));
        emit(RegistrationSuccess(value));
      case Err():
        emit(RegistrationChooseGuest(s.session, failed: true));
    }
  }

  void reset() => emit(const RegistrationIdle());
}
