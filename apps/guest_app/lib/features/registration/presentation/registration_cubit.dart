import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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

/// Token inválido, usado o expirado → error claro + reintentar.
final class RegistrationFailure extends RegistrationState {
  const RegistrationFailure(this.failure);
  final Failure failure;
}

class RegistrationCubit extends Cubit<RegistrationState> {
  RegistrationCubit(this._redeem) : super(const RegistrationIdle());

  final RedeemLinkToken _redeem;
  bool _locked = false;

  Future<void> onCodeScanned(String rawCode) async {
    if (_locked) return;
    _locked = true;
    emit(const RegistrationRedeeming());
    final result = await _redeem(rawCode.trim());
    emit(result.fold(
      RegistrationFailure.new,
      RegistrationSuccess.new,
    ));
    _locked = false;
  }

  void reset() => emit(const RegistrationIdle());
}
