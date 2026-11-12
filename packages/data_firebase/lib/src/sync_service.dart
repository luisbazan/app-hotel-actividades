import 'dart:async';

import 'package:core/core.dart';

import 'firestore_datasources.dart';

/// Vacía la [OfflineQueue] cuando vuelve la conectividad (RNF-6).
/// Escucha [ConnectivityService] y ejecuta las operaciones pendientes
/// contra Firestore con la hora original del dispositivo.
class FirebaseSyncService {
  FirebaseSyncService({
    required OfflineQueue queue,
    required ConnectivityService connectivity,
    required FirestoreCheckpointDataSource checkpoints,
    required FirestoreMessagingDataSource messaging,
    required String Function() stayIdProvider,
  })  : _queue = queue,
        _connectivity = connectivity,
        _checkpoints = checkpoints,
        _messaging = messaging,
        _stayId = stayIdProvider;

  final OfflineQueue _queue;
  final ConnectivityService _connectivity;
  final FirestoreCheckpointDataSource _checkpoints;
  final FirestoreMessagingDataSource _messaging;
  final String Function() _stayId;

  StreamSubscription<bool>? _sub;
  bool _syncing = false;

  void start() {
    _sub ??= _connectivity.onStatusChange.listen((connected) {
      if (connected) unawaited(syncNow());
    });
    unawaited(syncNow());
  }

  Future<void> stop() => _sub?.cancel() ?? Future.value();

  /// Sube todas las operaciones pendientes. Idempotente y seguro
  /// ante llamadas concurrentes.
  Future<int> syncNow() async {
    if (_syncing) return 0;
    _syncing = true;
    var uploaded = 0;
    try {
      final stayId = _stayId();
      if (stayId.isEmpty) return 0;
      for (final op in await _queue.pending()) {
        final result = switch (op.kind) {
          'checkpointScan' =>
            await _checkpoints.uploadScan(stayId, op.payload),
          'message' => await _messaging.uploadMessage(stayId, op.payload),
          _ => const Err<void>(UnexpectedFailure('kind desconocido')),
        };
        if (result.isOk) {
          await _queue.markDone(op.id);
          uploaded++;
        }
      }
    } finally {
      _syncing = false;
    }
    return uploaded;
  }
}
