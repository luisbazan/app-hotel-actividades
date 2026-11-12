# 01 — Visión y Alcance

> Actualizado con el flujo detallado del stakeholder y el mockup
> `design/guest/pantallas Mockup _ P1.pdf` (identidad Vira Vira / 6BEYOND).

## Problema

Hotel Vira Vira (lodge de aventura) organiza actividades guiadas para sus
huéspedes: treks, excursiones, experiencias gastronómicas. La coordinación
es manual, el huésped no tiene visibilidad de su itinerario, y en terreno
**no hay señal** — la app debe funcionar offline.

## Solución

App móvil del **huésped**: acceso digital sin contraseña (QR de registro),
itinerario dinámico por etapas con su guía asignado, escaneo de puntos de
control sin señal, canal directo con el hotel, feedback de un tap y
donaciones a la fundación. App para el **equipo del lodge** (recepción,
coordinador, guía): check-in y creación de cuenta, asignación guía–grupo,
gestión del itinerario y comunicación con el huésped.

## Actores

| Actor | Rol |
|---|---|
| Huésped | Se registra escaneando QR, ve itinerario, escanea puntos de control, se comunica, califica, dona. |
| Recepción | Crea la cuenta del huésped en check-in, registra perfil médico/preferencias, genera el QR de registro. |
| Coordinador | Asigna guía–grupo, arma y ajusta itinerarios, ve reportes de feedback. |
| Guía | Ve su trek activo, su grupo asignado y el perfil médico relevante del grupo. |
| Administración | Reportes de feedback e impacto de donaciones. |

## Flujo de alto nivel (según propuesta)

1. **Check-in con acceso digital inmediato** — Recepción crea la cuenta del
   huésped y registra su perfil (alergias, contacto de emergencia,
   preferencias). La app administrativa genera un **QR de registro** ligado
   a esa estadía. El huésped descarga la app y, en la **pantalla de
   registro** (primera apertura o token vencido), escanea ese QR: acceso
   sin formularios ni contraseñas. La app se presenta en su idioma
   (ES/EN/PT desde MVP).
2. **Itinerarios dinámicos y centralizados** — El coordinador asigna
   guía–grupo; el huésped ve etapas, horarios y perfil del guía. Cambios de
   última hora llegan por push. Todo queda registrado (Firestore). El guía
   ve el trek activo y su grupo.
3. **Navegación y acompañamiento digital** — El huésped lleva la actividad
   del día: etapas, tiempos, puntos de interés. Escanea códigos de puntos
   de control **sin señal**; al recuperar señal sincroniza a la nube.
4. **Canal directo huésped ↔ hotel** — Botón "Escribir al guía / Base del
   lodge". Push cuando hay cobertura; cola de mensajes offline.
5. **SOS** — (fase 2) SMS nativo con coordenadas GPS al número fijo del
   hotel; funciona con señal celular mínima; adjunta perfil médico básico.
   Lo tienen huésped y guía.
6. **Feedback de un tap** — Al terminar la actividad: "¿Cómo estuvo tu
   experiencia?" Malo/Regular/Bueno/Excelente (~3 s). Alimenta reportes en
   tiempo real.
7. **Impacto / donaciones** — Fundación Wild Impact: aporte con cargo a la
   habitación (sin formularios) o tarjeta/Apple/Google Pay.

## Alcance — MVP

**App huésped:**
- Pantalla de registro (onboarding): escaneo del QR administrativo al
  primer uso y cuando el token venza durante la estadía. Pantalla propuesta
  en `08` (pendiente de diseño formal).
- i18n ES / EN / PT desde el primer build.
- Perfil médico visible (alergias, contacto de emergencia).
- Home "Hoy": próxima actividad, checklist "Qué llevar", guía, accesos
  Mapa sin señal / Llamar / Ayuda, agenda "Más tarde".
- Detalle de actividad: horario (con aviso de cambios), punto de encuentro,
  clima, guía, qué llevar, "Comenzar actividad".
- Trek activo: paso actual / siguiente, tiempo transcurrido, ETA.
- Perfil del guía + itinerario por etapas.
- Escáner de códigos del lodge/sendero (puntos de control) **offline-first**.
- Canal de mensajes con guía/base con cola offline.
- Feedback 1-tap post-actividad.
- Donación a fundación: montos, cargo a habitación o pago con tarjeta.
- Bottom nav: Hoy / Mi estadía / Impacto / Lodge.

**App equipo (staff, una sola app con roles):**
- Login staff; vistas por rol.
- Recepción: check-in, crear cuenta del huésped, perfil médico y notas,
  generar/regenerar QR de registro.
- Coordinador: asignar guía–grupo, crear/editar itinerario por etapas,
  publicar cambios (→ push).
- Guía: trek activo, grupo asignado, checkpoints escaneados del grupo.
- Administración: reportes de feedback y donaciones.

**Backend:** Firebase (Firestore, Auth, Functions, FCM, Storage) detrás de
puertos/adaptadores.

## Alcance — Fase 2 (fuera del MVP, no bloquear en diseño)

- Mapas vectoriales offline (MBTiles), rutas GPX/KML, tracking GPS en vivo.
- SOS por SMS con coordenadas (se deja el botón/UX preparada).
- Video flyover 3D por trek completado.
- Integración PMS / cargos reales a folio del hotel.

## Decisiones registradas

| Decisión | Valor |
|---|---|
| Framework | Flutter (Android + iOS, una base de código) |
| Apps | `guest_app` + `staff_app` (roles: recepción/coordinador/guía/admin) |
| Identidad | Mockup Vira Vira — ver `08-pantallas-y-diseno.md` |
| Backend | Firebase por crear; servicios en `06` |
| Arquitectura | Clean Architecture — dominio independiente de Firebase |
| Idiomas | ES / EN / PT desde MVP |
| Conectividad | Offline-first en terreno: checkpoints, mensajes, itinerario cacheado |

## Supuestos a confirmar

- **Sin Stay Key** (cambio del stakeholder): el huésped no muestra ningún
  QR propio. Solo **escanea**: el QR de registro (pantalla inicial) y los
  códigos del lodge/sendero (checkpoints, menús). El botón "Stay Key" del
  header del mockup queda descartado hasta rediseño del header.
- Donación "cargo a habitación" en MVP solo registra el cargo pendiente; el
  cobro real lo hace el folio del hotel manualmente (sin integración PMS).
- Pago con tarjeta/Apple/Google Pay queda condicionado a definir gateway
  (Stripe u otro) — puede deslizarse a fase 2 si no hay decisión.
