# 03 — Flujos de usuario

> Actualizado según flujo detallado del stakeholder y mockup P1.

## F1 — Check-in con acceso digital inmediato

```
Recepción (staff app)                        Huésped
  │ login staff                                │
  │ crear estadía/cuenta del huésped           │
  │ registrar perfil: alergias, contacto de    │
  │   emergencia, preferencias                 │
  │                                            │ QR impreso/link a tiendas
  │                                            │ descarga la app
  │                                            │ primer uso: elige idioma
  │                                            │   ES / EN / PT
  │                                            │ → pantalla de REGISTRO
  │ genera QR de registro ───────────────────► │ escanea el QR
  │   (token ligado a la estadía)              │   que muestra recepción
  │                                            │ → validado → Home
  │                                            │
  │ (si el token vence durante la estadía      │
  │  regenera QR ────────────────────────────► │ misma pantalla de
  │                                            │ registro → re-escanea)
```

- **Sin Stay Key**: el huésped no muestra QR propio; solo escanea el QR de
  registro (generado por recepción) y los códigos del lodge/sendero.
- La pantalla de registro aparece en el primer uso y cada vez que el token
  venza (RF-H1/RF-H2). Pantalla propuesta en `08` (aún sin diseño formal).
- La app se presenta en el idioma del huésped (RF-H4).
- Perfil médico digitalizado y disponible para staff autorizado (RNF-5).

## F2 — Home "Hoy" e itinerario

```
App → Home "Hoy"
  ├─ Header: logo, fecha · clima, badge "Guardado sin señal"
  │    (botón "Stay Key" del mockup descartado — ver cambio en 01)
  ├─ Tarjeta "A continuación en Xh Ymin": actividad, hora, punto de
  │    encuentro, checklist "Llevo" (n de N listos), guía, Detalles
  ├─ Accesos: Mapa sin señal · Llamar · Ayuda
  ├─ "Más tarde": agenda del día (cena, etc.)
  └─ Card Fundación Wild Impact → F7
Bottom nav: Hoy · Mi estadía · Impacto · Lodge
```

Detalle de actividad (RF-H6/H7): horario, aviso destacado de cambio de
horario, punto de encuentro, clima, guía (→ perfil F4), qué llevar,
"Comenzar actividad" → F3.

## F3 — Trek activo (acompañamiento)

```
"Comenzar actividad" → estado EN CURSO
  ├─ "Disfruta el trekking, {nombre}"
  ├─ Paso N de M · siguiente etapa + hora
  ├─ Tiempo transcurrido · ETA al siguiente paso
  ├─ "Abrir ruta" (mapa; offline en MVP = datos cacheados,
  │   mapa vectorial en fase 2)
  └─ Escáner de puntos de control → F5
Al terminar → F6 (feedback)
```

## F4 — Perfil del guía

Desde detalle/tarjeta: foto, años guiando, especialidad, idiomas;
acciones "Escribir a {guía}" / "Base del lodge" (→ F5 chat);
itinerario por etapas con horas; "Ver ruta".

## F5 — Escáner y canal directo

```
Escáner ("Escanear código")
  ├─ apunta a código del lodge o del sendero (funciona sin señal)
  ├─ Punto de control → confirmación: nombre, actividad, hora;
  │     "Guardado en tu teléfono. Tu guía y el equipo del lodge lo
  │     verán apenas haya señal." → Volver a la ruta / Escanear otro
  └─ Otros tipos (menú, inscripción) → resolver según tipo

Mensajería
  ├─ "Escribir a {guía}" → chat con el guía asignado
  ├─ "Base del lodge" → chat con recepción/coordinación
  └─ Sin señal → mensaje queda en cola; se envía al sincronizar
```

## F6 — Feedback de un tap

```
Actividad termina → app pregunta "¿Cómo estuvo tu {actividad}, {nombre}?"
  ├─ Malo · Regular · Bueno · Excelente (un toque)
  ├─ Si "Excelente" → invita a donar (F7)
  └─ Resultado → reportes en tiempo real (admin)
También inline en Home al volver: "¿CÓMO ESTUVO? Terminó HH:MM"
```

## F7 — Impacto / donación (Fundación Wild Impact)

```
Card/pantalla fundación → "Donar"
  ├─ Elige aporte: $10 / $25 / $50 / $100 / Otro monto
  ├─ Cómo pagar:
  │    ├─ Cargar a mi habitación (sin formularios; se paga en check-out)
  │    └─ Tarjeta / Apple Pay / Google Pay (requiere conexión)
  └─ "Gracias, {nombre}": monto, medio, recibo al email
       → Volver a mi día · Compartir con amigos
```

## F8 — Staff app (por rol)

```
Login staff → vista según rol

Recepción:   buscar reserva → check-in → crear cuenta → registrar
             perfil médico/preferencias → generar QR de registro →
             mostrarlo para que el huésped lo escanee
Coordinador: asignar guía–grupo → armar itinerario por etapas →
             publicar; cambios → push al huésped + audit log
Guía:        trek activo → grupo asignado + paso actual →
             checkpoints del grupo (sincronizados) → perfil médico
             resumido del grupo
Admin:       reportes feedback + donaciones
```

## Secuencia completa

```
Huésped          Recepción       Coordinador      Guía         Backend
  │                 │                │             │             │
  │ llega           │ check-in,      │             │             │
  │                 │ perfil, acceso │             │          ──►│ persiste
  │ descarga app    │                │ asigna      │          ──►│
  │ + idioma        │                │ guía–grupo  │             │
  │ escanea QR ◄────│ (lo muestra)   │             │             │
  │ ve itinerario ◄──────────────────────────────────────────────│
  │                 │                │ cambia hora │          ──►│ push
  │◄─ push + aviso ──────────────────────────────────────────────│
  │ trek + checkpoints (offline) ── guarda local ───────────────►│ (al sync)
  │ mensajes (cola offline) ────────────────────────────────────►│
  │ feedback 1-tap ─────────────────────────────────────────────►│ reportes
  │ donación cargo a habitación ────────────────────────────────►│ folio
```

## Casos borde

| Caso | Comportamiento |
|---|---|
| Sin señal en terreno | Todo lo local funciona: itinerario cacheado, checkpoints, cola de mensajes. Badge "Guardado sin señal". Al volver señal → sync. |
| Checkpoint escaneado dos veces | Se registra como scan adicional (idempotente por checkpoint+huésped: opción deduplicar último). |
| Huésped sin smartphone | Itinerario en papel por recepción (proceso manual). |
| Token vencido en estadía | App vuelve a pantalla de registro; recepción regenera el QR (RF-S4). |
| Huésped cambia de teléfono | Reinstala app → registro con QR nuevo que recepción genera; el anterior queda revocado. |
| Guía sin señal | Ve último estado sincronizado del grupo; sus scans también encolan. |
| Estadía finalizada | Home muestra cierre/agradecimiento; sesión y tokens se desactivan. |
