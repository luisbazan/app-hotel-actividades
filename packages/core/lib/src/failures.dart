import 'package:equatable/equatable.dart';

/// Error de dominio. La capa de presentación lo mapea a mensajes localizados.
sealed class Failure extends Equatable {
  const Failure([this.message]);

  final String? message;

  @override
  List<Object?> get props => [message];
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message]);
}

final class OfflineFailure extends Failure {
  const OfflineFailure([super.message]);
}

final class InvalidTokenFailure extends Failure {
  const InvalidTokenFailure([super.message]);
}

final class TokenExpiredFailure extends Failure {
  const TokenExpiredFailure([super.message]);
}

final class TokenConsumedFailure extends Failure {
  const TokenConsumedFailure([super.message]);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message]);
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([super.message]);
}

final class ValidationFailure extends Failure {
  const ValidationFailure([super.message]);
}

final class CacheFailure extends Failure {
  const CacheFailure([super.message]);
}

final class SyncConflictFailure extends Failure {
  const SyncConflictFailure([super.message]);
}

/// Otro guía tomó la ficha primero; [message] es su nombre.
final class HandoffTakenFailure extends Failure {
  const HandoffTakenFailure([super.message]);
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message]);
}
