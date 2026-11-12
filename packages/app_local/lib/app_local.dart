/// Adaptadores de almacenamiento local y conectividad.
/// Implementan puertos de `core` — no exponen tipos de Hive a domain.
library;

import 'package:hive_ce_flutter/hive_flutter.dart';

import 'src/offline_queue.dart';
import 'src/session_cache.dart';

export 'src/connectivity.dart';
export 'src/offline_queue.dart';
export 'src/session_cache.dart';

/// Inicializa Hive y abre las boxes usadas por los adaptadores.
/// Llamar una vez en `main()` antes de componer DI.
Future<AppLocalServices> initAppLocal() async {
  await Hive.initFlutter();
  final sessionBox = await Hive.openBox<String>(HiveSessionCache.boxName);
  final queueBox = await Hive.openBox<String>(HiveOfflineQueue.boxName);
  return AppLocalServices(
    sessionCache: HiveSessionCache(sessionBox),
    offlineQueue: HiveOfflineQueue(queueBox),
  );
}

final class AppLocalServices {
  const AppLocalServices({
    required this.sessionCache,
    required this.offlineQueue,
  });

  final HiveSessionCache sessionCache;
  final HiveOfflineQueue offlineQueue;
}
