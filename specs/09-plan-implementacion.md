# 09 — Plan de implementación

Derivado de specs aprobadas (v3). Orden por capas de abajo hacia arriba:
dominio puro primero (sin dependencias), luego adaptadores, luego apps.

## Milestones

### M0 — Scaffold del monorepo
- `melos.yaml` + estructura `apps/` + `packages/`.
- `flutter create` guest_app y staff_app (org: `com.viravira` u otro a definir).
- Paquetes Dart/Flutter: `core`, `data_firebase`, `app_local`,
  `design_system`.
- `analysis_options.yaml` compartido (`flutter_lints`) en todos los paquetes.
- Criterio de salida: `melos run analyze` pasa; ambas apps arrancan.

### M1 — `packages/core` (dominio puro, cero Flutter/Firebase)
- Entidades: `Stay`, `Guest`, `GuestProfile`, `ScheduledActivity`,
  `ActivityStage`, `Activity`, `Guide`, `Checkpoint`, `CheckpointScan`,
  `Message`, `Feedback`, `Donation`, `LinkToken`, `StaffUser`,
  `AuditEvent` (spec `05`).
- Puertos (interfaces): todos los `*Repository` + `SessionCache`,
  `OfflineQueue`, `ConnectivityService`, `NotificationService`.
- `Either`/`Failure` + jerarquía de failures.
- Use cases iniciales: `RedeemLinkToken`, `WatchItinerary`,
  `GetTodayAgenda`, `SubmitFeedback`, `CheckInGuest`, `GenerateLinkToken`,
  `AssignGuideToGroup`, `GetActiveTrek`, `RecordCheckpointScan`,
  `SendMessageQueued`, `PledgeDonation`, `SyncPendingData`.
- Tests unitarios de use cases con fakes.

### M2 — `packages/design_system`
- Tokens de `08`: colores (crema/verde bosque/dorado), tipografías
  serif+sans, radios, chips, cards, CTA dark, bottom nav.
- Widgets: `VvCard`, `VvPrimaryButton`, `VvChecklistItem`,
  `OfflineBadge`, `RatingRow` (Malo/Regular/Bueno/Excelente), `VvStageRow`.
- ARB/strings compartidos base.

### M3 — `guest_app` shell + registro (P0)
- `go_router`: `P0 registro` ↔ `Hoy` + bottom nav (Hoy/Mi
  estadía/Impacto/Lodge).
- Flujo de registro: selector idioma → escáner QR (`mobile_scanner`) →
  canje de token → `SessionCache` → Home. Re-registro al vencer token.
- i18n wiring es/en/pt desde el inicio.
- Estados vacíos/skeleton por pantalla con datos mock (puertos fake en DI
  mientras no hay backend).

### M4 — `packages/app_local` + `data_firebase`
- `HiveSessionCache`, `HiveOfflineQueue` (scans + mensajes pendientes),
  `ConnectivityPlusService`, `SyncService` (vacía cola al reconectar).
- Adaptadores Firebase detrás de `firebase_options.dart` **solo en
  `data_firebase`**: Firestore datasources, Functions (linkToken,
  donation), Auth (custom token + staff), FCM.
- Reglas de acceso `firestore.rules` + índices.
- Swap de bindings por flag/env en `injection.dart` (fake ↔ firebase).

### M5 — Features guest (vertical slices)
1. Home "Hoy" (P1) + detalle actividad (P2) + aviso cambio horario.
2. Trek activo (P6) + perfil guía + etapas (P7).
3. Escáner checkpoints offline (P5/P9) + sync.
4. Feedback 1-tap (P3/P10).
5. Impacto/donación (P4/P8/P11) — cargo a habitación primero.
6. Chat guía/base con cola offline.
7. Push de cambios (FCM).

### M6 — `staff_app`
- Login + custom claims → shell por rol.
- Recepción: buscar reserva → check-in → perfil médico → **generar QR de
  registro** en pantalla.
- Coordinador: catálogo → asignar guía–grupo → etapas → publicar (audit).
- Guía: trek activo + grupo + scans + resumen médico.
- Admin: reportes feedback/donaciones.

### M7 — Verificación SDD
- Grep-guard: cero imports `firebase_*` en `domain`/`presentation` (test
  automatizado o script en CI).
- Test de integración offline→sync con emuladores.
- Checklist de criterios de aceptación de `07`.

## Orden de trabajo inmediato

1. M0 scaffold.
2. M1 dominio completo (bloqueante para todo lo demás).
3. M2 design system en paralelo lógico.
4. M3 con puertos fake → demo navegable antes de conectar Firebase.
