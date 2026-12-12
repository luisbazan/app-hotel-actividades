import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class RegisterGuestState {
  const RegisterGuestState();
}

final class RegisterGuestIdle extends RegisterGuestState {
  const RegisterGuestIdle();
}

final class RegisterGuestSaving extends RegisterGuestState {
  const RegisterGuestSaving();
}

final class RegisterGuestSuccess extends RegisterGuestState {
  const RegisterGuestSuccess(this.stay);
  final Stay stay;
}

final class RegisterGuestFailure extends RegisterGuestState {
  const RegisterGuestFailure(this.failure);
  final Failure failure;
}

/// Alta manual del huésped en recepción (RF-S2).
class RegisterGuestCubit extends Cubit<RegisterGuestState> {
  RegisterGuestCubit(this._register) : super(const RegisterGuestIdle());

  final RegisterGuest _register;

  Future<void> submit(Stay stay) async {
    emit(const RegisterGuestSaving());
    final result = await _register(stay);
    emit(result.fold(RegisterGuestFailure.new, RegisterGuestSuccess.new));
  }
}
