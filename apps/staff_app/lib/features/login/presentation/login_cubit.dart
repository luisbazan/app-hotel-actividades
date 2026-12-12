import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../injection.dart';

sealed class LoginState {
  const LoginState();
}

final class LoginIdle extends LoginState {
  const LoginIdle();
}

final class LoginLoading extends LoginState {
  const LoginLoading();
}

final class LoginSuccess extends LoginState {
  const LoginSuccess(this.user);
  final StaffUser user;
}

final class LoginFailure extends LoginState {
  const LoginFailure(this.failure);
  final Failure failure;
}

class LoginCubit extends Cubit<LoginState> {
  LoginCubit(this._signIn, this._holder) : super(const LoginIdle());

  final SignInStaff _signIn;
  final StaffSessionHolder _holder;

  Future<void> submit(String email, String password) async {
    if (isClosed) return;
    emit(const LoginLoading());
    final result = await _signIn(email.trim(), password);
    if (result case Ok(:final value)) _holder.user = value;
    emit(result.fold(LoginFailure.new, LoginSuccess.new));
  }
}
