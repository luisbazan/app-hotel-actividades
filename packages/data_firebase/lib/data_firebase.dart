/// Adaptadores Firebase de los puertos de `core`.
/// Todo tipo de Firebase queda confinado a este paquete (RNF-1).
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core/core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options_guest.dart' as guest_opts;
import 'firebase_options_staff.dart' as staff_opts;
import 'src/auth_datasource.dart';
import 'src/fcm_service.dart';
import 'src/firestore_datasources.dart';
import 'src/sync_service.dart';

export 'src/auth_datasource.dart';
export 'src/fcm_service.dart';
export 'src/firestore_datasources.dart';
export 'src/sync_service.dart';

/// Bindings de los adaptadores listos para registrar en DI.
final class FirebaseBindings {
  const FirebaseBindings({
    required this.auth,
    required this.linkTokens,
    required this.stays,
    required this.itinerary,
    required this.catalog,
    required this.guides,
    required this.checkpoints,
    required this.messaging,
    required this.feedback,
    required this.donations,
    required this.assignments,
    required this.guideOps,
    required this.notifications,
    required this.sync,
  });

  final FirebaseAuthDataSource auth;
  final FirestoreLinkTokenDataSource linkTokens;
  final FirestoreStayDataSource stays;
  final FirestoreItineraryDataSource itinerary;
  final FirestoreActivityDataSource catalog;
  final FirestoreGuideDataSource guides;
  final FirestoreCheckpointDataSource checkpoints;
  final FirestoreMessagingDataSource messaging;
  final FirestoreFeedbackDataSource feedback;
  final FirestoreDonationDataSource donations;
  final FirestoreAssignmentDataSource assignments;
  final FirestoreGuideOpsDataSource guideOps;
  final FcmNotificationService notifications;
  final FirebaseSyncService sync;
}

/// Sabor de app — cada una tiene su propio `firebase_options` (los appIds
/// de Android/iOS difieren por bundle id).
enum VvApp { guest, staff }

/// Inicializa Firebase (offline persistence incluida por defecto en
/// Firestore móvil) y compone los adaptadores.
Future<FirebaseBindings> initDataFirebase({
  required VvApp app,
  required OfflineQueue offlineQueue,
  required ConnectivityService connectivity,
  required String Function() stayIdProvider,
}) async {
  await Firebase.initializeApp(
    options: switch (app) {
      VvApp.guest => guest_opts.DefaultFirebaseOptions.currentPlatform,
      VvApp.staff => staff_opts.StaffFirebaseOptions.currentPlatform,
    },
  );

  final db = FirebaseFirestore.instance;
  final auth = FirebaseAuth.instance;
  final fcm = FirebaseMessaging.instance;

  final stays = FirestoreStayDataSource(db);
  final checkpoints = FirestoreCheckpointDataSource(db, offlineQueue);
  final messaging = FirestoreMessagingDataSource(db, offlineQueue);
  final sync = FirebaseSyncService(
    queue: offlineQueue,
    connectivity: connectivity,
    checkpoints: checkpoints,
    messaging: messaging,
    stayIdProvider: stayIdProvider,
  );

  return FirebaseBindings(
    auth: FirebaseAuthDataSource(auth, db),
    linkTokens: FirestoreLinkTokenDataSource(db, auth),
    stays: stays,
    itinerary: FirestoreItineraryDataSource(db),
    catalog: FirestoreActivityDataSource(db),
    guides: FirestoreGuideDataSource(db),
    checkpoints: checkpoints,
    messaging: messaging,
    feedback: FirestoreFeedbackDataSource(db),
    donations: FirestoreDonationDataSource(db),
    assignments: FirestoreAssignmentDataSource(db),
    guideOps: FirestoreGuideOpsDataSource(db),
    notifications: FcmNotificationService(fcm),
    sync: sync,
  );
}
