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

## Estado del setup (proyecto `andbeyond-7355f`)

Hecho:
- Apps registradas: `com.viravira.guest_app` / `com.viravira.guestApp`
  (huésped) y `com.viravira.staff_app` / `com.viravira.staffApp` (staff).
- `firebase_options_guest.dart` y `firebase_options_staff.dart` viven en
  `packages/data_firebase/lib/` — seleccionados por `VvApp` en
  `initDataFirebase()`. Nada de `firebase_*` en `domain`/`presentation`.
- `google-services.json` + `GoogleService-Info.plist` en cada app
  (gitignored); google-services plugin aplicado, `minSdk = 23`.
- `firestore.rules` + `firestore.indexes.json` en raíz, `.firebaserc` →
  proyecto por defecto. Emuladores configurados en `firebase.json`.
- `functions/` (TS): `generateLinkToken`, `redeemLinkToken` (custom token
  con claim `stayId`), `revokeLinkToken`, `notifyItineraryChange`
  (trigger → FCM), `setStaffClaims`. Compila con `npm run build`.
- `FirebaseSyncService`: vacía la cola offline al recuperar señal.
- Swap fake↔firebase: `--dart-define=USE_FAKE_BACKEND=true`.

Pendiente (requiere acciones en consola):
- Habilitar Auth Email/Password + crear usuarios staff.
- Ejecutar `setStaffClaims` para asignar `{role, hotelId}` a cada staff.
- `firebase deploy --only firestore:rules,firestore:indexes,functions`.
- Habilitar FCM/APNs (subir key de Apple) para push en iOS.
