# 06 — Firebase y estrategia de desacople

## Servicios Firebase — MVP en plan Spark (SIN Cloud Functions)

> Decisión del stakeholder: **no habilitar Functions** en el MVP
> (requiere plan Blaze). El flujo se resuelve con Firestore + Auth
> anónima + Security Rules como validador. El código de `functions/`
> queda listo para fase 2.

| Servicio | Uso MVP |
|---|---|
| **Cloud Firestore** | Todo el dominio + `linkTokens` + `linkedGuests` en la estadía. Offline persistence nativo (RNF-6). |
| **Firebase Auth** | Staff: email/password. **Huésped: `signInAnonymously()`** — vínculo vía `stay.linkedGuests[uid]`. |
| **Security Rules** | Validador de tokens: `get` de `linkTokens` solo si vigente/no consumido/no revocado; update solo `consumedBy = request.auth.uid`; vínculo solo `linkedGuests[propio uid]`; roles staff leídos del doc `staff/{uid}` — sin custom claims. |
| **Cloud Messaging (FCM)** | SDK integrado; **entrega server-side a fase 2** (requiere trigger). En MVP el stream actualiza el itinerario en vivo + notificaciones locales posibles. |
| **Cloud Storage** | Fotos de guías, actividades, fundación. |
| **Crashlytics + Analytics** | RNF-10. |
| ~~Cloud Functions~~ | **Fase 2** (Blaze): código ya escrito en `functions/` (`generateLinkToken`, `redeemLinkToken`, `revokeLinkToken`, `notifyItineraryChange`, `setStaffClaims`) — desplegar cuando se habilite. |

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
| `AuthRepository` | `FirebaseAuthDataSource` (staff pwd + **auth anónima** huésped; rol staff desde doc `staff/{uid}`) |
| `LinkTokenRepository` | `FirestoreLinkTokenDataSource` (token aleatorio 192 bits; canje validado por rules) |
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

## Seguridad (MVP sin Functions)

- QR de registro: token opaco **192 bits** (doc id de `linkTokens`),
  expiración ≤ 48 h. Anti-enumeración: `list` denegado; `get` solo si el
  token está vigente. El canje es una transacción de rules: solo
  `consumedAt + consumedBy = request.auth.uid`.
- Roles staff: doc `staff/{uid}` con `{hotelId, role}` leído por `get()`
  en rules. Sin custom claims (eso sería fase 2 con `setStaffClaims`).
- Vínculo huésped: `stay.linkedGuests[uid]=true`; el huésped solo puede
  agregar su propio uid (diff restringido en rules).
- Perfil médico: `staff/{uid}` + roles limitan lectura; resumen de guía
  vía colección derivada si hace falta.
- Limitaciones aceptadas del MVP (recuperables en fase 2 con Functions):
  canje no atómico extremo a extremo, sesión del huésped sin revocación
  server-side (se controla por `checkOut` y revocación del staff),
  notificaciones push server-side.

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
- `firestore.rules` (MVP sin Functions: auth anónima + staff doc +
  linkedGuests) + `firestore.indexes.json` en raíz; compilación
  verificada con `firebase deploy --dry-run`.
- `functions/` (TS): código de fase 2 escrito (`generateLinkToken`,
  `redeemLinkToken`, `revokeLinkToken`, `notifyItineraryChange`,
  `setStaffClaims`) — compila, **no se despliega** en MVP.
- `FirebaseSyncService`: vacía la cola offline al recuperar señal.
- Swap fake↔firebase: `--dart-define=USE_FAKE_BACKEND=true`.

Pendiente (requiere acciones en consola):
- Habilitar Auth **Email/Password** y **Anonymous** + crear usuarios staff.
- Crear docs `staff/{uid}` con `{hotelId, role}` para el equipo.
- `firebase deploy --only firestore:rules,firestore:indexes`.
- Fase 2: habilitar Blaze → deploy functions → FCM/APNs.
