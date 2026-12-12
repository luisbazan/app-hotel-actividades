/// Adaptadores de almacenamiento local y conectividad.
/// Implementan puertos de `core` — no exponen tipos de Hive a domain.
library;

import 'package:hive_ce_flutter/hive_flutter.dart';

import 'src/guest_data_store.dart';
import 'src/media_cache.dart';
import 'src/offline_queue.dart';
import 'src/session_cache.dart';

export 'src/connectivity.dart';
export 'src/guest_data_store.dart';
export 'src/media_cache.dart';
export 'src/offline_queue.dart';
export 'src/session_cache.dart';

/// Inicializa Hive y abre las boxes usadas por los adaptadores.
/// Llamar una vez en `main()` antes de componer DI.
Future<AppLocalServices> initAppLocal() async {
  await Hive.initFlutter();
  final sessionBox = await Hive.openBox<String>(HiveSessionCache.boxName);
  final queueBox = await Hive.openBox<String>(HiveOfflineQueue.boxName);
  final guestDataBox =
      await Hive.openBox<String>(HiveGuestDataStore.boxName);
  final mediaBox = await Hive.openBox<String>(FileMediaCache.boxName);
  return AppLocalServices(
    sessionCache: HiveSessionCache(sessionBox),
    offlineQueue: HiveOfflineQueue(queueBox),
    guestDataStore: HiveGuestDataStore(guestDataBox),
    mediaCache: FileMediaCache(mediaBox),
  );
}

final class AppLocalServices {
  const AppLocalServices({
    required this.sessionCache,
    required this.offlineQueue,
    required this.guestDataStore,
    required this.mediaCache,
  });

  final HiveSessionCache sessionCache;
  final HiveOfflineQueue offlineQueue;
  final HiveGuestDataStore guestDataStore;
  final FileMediaCache mediaCache;
}
