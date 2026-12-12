import 'dart:convert';

import 'package:core/core.dart';
import 'package:hive_ce/hive.dart';

/// Persiste la [GuestSession] del huésped en Hive (RF-H3).
class HiveSessionCache implements SessionCache {
  HiveSessionCache(this._box);

  static const boxName = 'session';
  static const _key = 'guestSession';

  final Box<String> _box;

  @override
  Future<GuestSession?> read() async {
    final raw = _box.get(_key);
    if (raw == null) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return GuestSession(
      stayId: map['stayId'] as String,
      authToken: map['authToken'] as String,
      expiresAt: DateTime.parse(map['expiresAt'] as String),
      guestName: map['guestName'] as String? ?? '',
      guestId: map['guestId'] as String? ?? '',
    );
  }

  @override
  Future<void> save(GuestSession session) => _box.put(
        _key,
        jsonEncode({
          'stayId': session.stayId,
          'authToken': session.authToken,
          'expiresAt': session.expiresAt.toIso8601String(),
          'guestName': session.guestName,
          'guestId': session.guestId,
        }),
      );

  @override
  Future<void> clear() => _box.delete(_key);
}
