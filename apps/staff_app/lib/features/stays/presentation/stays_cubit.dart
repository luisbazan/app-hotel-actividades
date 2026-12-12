import 'package:core/core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class StaysState {
  const StaysState();
}

final class StaysLoading extends StaysState {
  const StaysLoading();
}

final class StaysLoaded extends StaysState {
  const StaysLoaded(this.arrivals);

  /// Reservas de la hoja que llegan hoy, con su check-in si ya se hizo.
  final List<Arrival> arrivals;
}

final class StaysFailure extends StaysState {
  const StaysFailure(this.failure);
  final Failure failure;
}

/// Inicio de recepción: solo las llegadas del día según la hoja.
class StaysCubit extends Cubit<StaysState> {
  StaysCubit(this._arrivals, this._hotelId) : super(const StaysLoading());

  final ListTodayArrivals _arrivals;
  final String _hotelId;

  Future<void> load({bool refresh = false}) async {
    if (state is! StaysLoaded) emit(const StaysLoading());
    final result = await _arrivals(_hotelId, DateTime.now(), refresh: refresh);
    if (isClosed) return;
    emit(switch (result) {
      Ok(:final value) => StaysLoaded(value),
      Err(:final failure) => StaysFailure(failure),
    });
  }

  Future<void> refresh() => load();

  /// Deslizar hacia abajo: hoja de reservas y Firestore desde la nube.
  Future<void> pull() => load(refresh: true);
}
