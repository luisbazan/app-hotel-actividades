import 'dart:async';
import 'dart:convert';

import 'package:core/core.dart';
import 'package:hive_ce/hive.dart';

/// Cola persistente de operaciones sin señal (scans, mensajes) — RNF-6.
/// `SyncService` la vacía al recuperar conectividad.
class HiveOfflineQueue implements OfflineQueue {
  HiveOfflineQueue(this._box);

  static const boxName = 'offlineQueue';

  final Box<String> _box;
  final _pendingCount = StreamController<int>.broadcast();

  void _emit() {
    if (!_pendingCount.isClosed) _pendingCount.add(_box.length);
  }

  @override
  Future<void> enqueue(QueuedOperation op) async {
    await _box.put(
      op.id,
      jsonEncode({
        'id': op.id,
        'kind': op.kind,
        'payload': op.payload,
        'createdAt': op.createdAt.toIso8601String(),
      }),
    );
    _emit();
  }

  @override
  Future<List<QueuedOperation>> pending() async => _box.values
      .map((raw) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        return QueuedOperation(
          id: map['id'] as String,
          kind: map['kind'] as String,
          payload: (map['payload'] as Map).cast<String, Object?>(),
          createdAt: DateTime.parse(map['createdAt'] as String),
        );
      })
      .toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<void> markDone(String operationId) async {
    await _box.delete(operationId);
    _emit();
  }

  @override
  Stream<int> get pendingCount {
    _emit();
    return _pendingCount.stream;
  }
}
