# 06 — Firebase y estrategia de desacople

## Servicios Firebase requeridos (proyecto por crear)

| Servicio | Uso |
|---|---|
| **Cloud Firestore** | Estadías, actividades programadas, etapas, checkpoints, mensajes, feedback, donaciones, audit log. Offline persistence nativo para RNF-6. |
| **Firebase Auth** | Staff: email/password. Huésped: custom token emitido por Function al descargar su acceso (sin contraseña). |
| **Cloud Functions** | `generateLinkToken` (staff), `redeemLinkToken` (huésped: valida + emite custom token), `revokeLinkToken`, `recordDonation`, `notifyItineraryChange` (trigger → FCM). |
| **Cloud Messaging (FCM)** | **MVP**: push de cambios de itinerario y mensajes del lodge (RF-H16). `guestDevices.fcmToken`. |
| **Cloud Storage** | Fotos de guías, imágenes de actividades, assets de la fundación. |
| **Crashlytics + Analytics** | RNF-10. |
| **(Fase 2)** | Functions para flyover 3D; Storage para MBTiles/GPX. |

## Offline-first (RNF-6)

- **Firestore offline persistence** cachea itinerario/actividades → la app
  muestra lo último conocido sin señal.
- **Scans de checkpoints y mensajes** se guardan primero en cola local
  (paquete `app_local`, p. ej. Hive/Drift) con `pendingSync`; un worker los
  sube al recuperar conectividad. Esto NO depende de la persistencia de
  Firestore para no acoplar la cola al SDK.
- Conectividad detectada por `connectivity_plus`; `SyncService` en domain
  orquesta la subida (patrón Observer sobre el estado de red).

## Puertos de domain ↔ adaptadores Firebase

| Puerto (domain) | Adaptador hoy |
|---|---|
| `AuthRepository` | `FirebaseAuthDataSource` (staff pwd + custom token huésped) |
| `LinkTokenRepository` | `FunctionsLinkTokenDataSource` (generate/redeem/revoke) |
| `StayRepository` | `FirestoreStayDataSource` |
| `ItineraryRepository` | `FirestoreItineraryDataSource` (stream de actividades + etapas) |
| `ActivityCatalogRepository` | `FirestoreActivityDataSource` |
| `GuideRepository` | `FirestoreGuideDataSource` |
| `CheckpointRepository` | `FirestoreCheckpointDataSource` + cola local de scans |
| `MessagingRepository` | `FirestoreMessagingDataSource` + cola local |
| `FeedbackRepository` | `FirestoreFeedbackDataSource` |
| `DonationRepository` | `FunctionsDonationDataSource` |
| `StaffRepository` | `FirestoreStaffDataSource` |
| `NotificationService` | `FcmNotificationService` |
| `SessionCache` / `OfflineQueue` | `HiveSessionCache`, `HiveOfflineQueue` |
| `ConnectivityService` | `ConnectivityPlusService` |

## Seguridad

- QR de registro: token opaco ≥128 bits con expiración corta, doc en
  `linkTokens` no legible por cliente; canje solo vía `redeemLinkToken`
  que emite custom token de Auth ligado al `stayId`.
- Rules de Firestore según matriz de `05`; rol staff vía custom claims
  (`staff.role`, `staff.hotelId`) seteados por Function.
- Perfil médico: reglas limitan lectura; el guía lee vista resumida
  (Function `getGroupMedicalSummary` o colección derivada).

## Migración de backend (prueba de la arquitectura)

Cambiar a REST propio = nuevo `packages/data_rest` implementando los
mismos puertos + cambiar bindings en `injection.dart`. `domain/` y
`presentation/` intactos. Interfaces sin tipos Firebase.

## Setup (cuando crees el proyecto)

1. `firebase init`: Firestore, Functions (TS), Storage, FCM, Emulators.
2. Auth: Email/Password + Custom provider.
3. Custom claims para roles staff (seteados por Function admin).
4. `firestore.rules` + `firestore.indexes.json` versionados en repo.
5. `flutterfire configure` → `firebase_options.dart` **solo en
   `data_firebase`**. Nada de `firebase_*` en `domain`/`presentation`.
6. Emuladores para dev y tests de integración.
