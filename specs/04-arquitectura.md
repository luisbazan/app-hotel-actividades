# 04 — Arquitectura

Objetivo central (RNF-1): **el dominio y la presentación no conocen
Firebase**. Cambiar de backend solo impacta `data`. SOLID + patrones.

## Capas (Clean Architecture)

```
┌─────────────────────────────────────────────────┐
│ presentation  (páginas, widgets, BLoCs/Cubits)  │  depende de ──┐
├─────────────────────────────────────────────────┤               │
│ domain        (entities, repo interfaces,       │  sin deps     │
│                use cases, failures)             │  externas     │
├─────────────────────────────────────────────────┤               │
│ data          (repo impls, datasources, DTOs)   │  depende de ──┘
└─────────────────────────────────────────────────┘
```

Las flechas apuntan hacia adentro. Flutter/Firebase solo en los bordes.

### Domain (núcleo puro, sin Flutter ni Firebase)

- `entities/` — `Stay`, `Guest`, `GuestProfile`, `ScheduledActivity`,
  `ActivityStage`, `Guide`, `Checkpoint`, `CheckpointScan`, `Message`,
  `Feedback`, `Donation`, `LinkToken`, `StaffUser`, `AuditEvent`.
- `repositories/` — interfaces (puertos): `StayRepository`,
  `ItineraryRepository`, `ActivityCatalogRepository`, `GuideRepository`,
  `CheckpointRepository`, `MessagingRepository`, `FeedbackRepository`,
  `DonationRepository`, `LinkTokenRepository`, `AuthRepository`,
  `StaffRepository`, `OfflineQueue`, `SessionCache`,
  `ConnectivityService`, `NotificationService`.
- `usecases/` — una acción por clase. Ej.: `GetTodayAgenda`,
  `WatchItinerary`, `StartActivity`, `RecordCheckpointScan`,
  `SendMessageQueued`, `SubmitFeedback`, `PledgeDonation`,
  `AssignGuideToGroup`, `UpdateActivitySchedule`, `CheckInGuest`,
  `GetActiveTrek`, `RedeemLinkToken`, `GenerateLinkToken`,
  `SyncPendingData`.
- `failures/` — `Failure` → `NetworkFailure`, `OfflineFailure`,
  `InvalidTokenFailure`, `NotFoundFailure`, `UnauthorizedFailure`,
  `SyncConflictFailure`.

### Data (adaptadores)

- `repositories/` — impls de puertos; convierten DTO→entity (Mapper).
- `datasources/remote/` — `FirestoreXxxDataSource`,
  `FunctionsXxxDataSource`, `FcmNotificationService`.
- `datasources/local/` — `HiveSessionCache`, `HiveOfflineQueue`
  (scans + mensajes pendientes).
- `sync/` — `SyncService`: observa `ConnectivityService`, vacía la cola
  offline y refresca streams. Orquesta sincronización post-terreno.

### Presentation

- Estado: **flutter_bloc** (BLoC/Cubit). Pantallas consumen casos de uso.
- Navegación: `go_router`.
- i18n: `flutter_localizations` + ARB (es/en/pt); `LanguageBloc`.
- UI fiel a mockup vía `design_system` (tokens en `08`).

## Monorepo

```
repo/
├─ apps/
│  ├─ guest_app/          # huésped: Hoy / Mi estadía / Impacto / Lodge
│  └─ staff_app/          # equipo: recepción · coordinador · guía · admin
│                         #   (una app, vistas por rol del claim)
├─ packages/
│  ├─ core/               # domain compartido: entities, puertos,
│  │                      # use cases, failures, Either, SyncService (contrato)
│  ├─ data_firebase/      # adaptadores Firebase (Firestore, Functions,
│  │                      #   Auth, FCM, Storage)
│  ├─ app_local/          # cache + cola offline (Hive), connectivity
│  └─ design_system/      # tema Vira Vira: colores, tipografía, widgets
└─ specs/, design/
```

- Gestión: **melos**.
- Cada app: `lib/features/<feature>/{domain,data,presentation}` para lo
  propio; lo común vive en `core`.
- Migración de backend = nuevo `data_rest` + cambiar bindings de DI.
  Las apps no se tocan.

## Inyección de dependencias

- `get_it` + `injectable`. Composición en `lib/injection.dart` por app.
- BLoCs reciben use cases por constructor.
- Rol staff resuelto al login → se registran las rutas/features visibles.

## Patrones aplicados

| Patrón | Dónde |
|---|---|
| Repository (puerto/adaptador) | `domain/repositories` + `data/repositories` |
| Use Case / Interactor | `domain/usecases` (SRP) |
| Adapter | datasources (Firestore, Functions, Hive, FCM) |
| DI | `get_it` composición raíz |
| BLoC (Observer) | presentation: eventos → estados inmutables |
| Either/Result | errores sin excepciones en use cases |
| Mapper/Factory | DTO ↔ entity en `data/models` |
| Strategy | impls intercambiables de un puerto (Firebase↔REST) |
| Facade | `LinkTokenRepository` oculta Functions al dominio |
| Offline Queue (Command) | scans/mensajes como comandos persistidos que `SyncService` ejecuta al reconectar |

## Errores

- Data lanza excepciones técnicas; repositories devuelven
  `Either<Failure, T>`; presentation mapea `Failure` a mensajes
  localizados.

## Calidad

- Lint: `flutter_lints`/`very_good_analysis` en todos los paquetes.
- Tests: unitarios de use cases/repos con fakes de puertos (gratis por
  interfaces); widget tests de pantallas clave; test de integración del
  flujo offline → sync con emuladores.
- CI: `melos run analyze` + `melos run test`.
