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

## F0 — Tramo 0 · Check-in del staff (recepción y guía)

Fuente: mockup Me-fi «Tramo 0 · Check-in del staff» (incluye notas de Carlos del 23-nov).

1. **0.1 Escanear pasaporte** (`/checkin`): la cámara lee la MRZ (OCR on-device, ML Kit) y valida los dígitos de control. El primer pasaporte busca la reserva pendiente del hotel (n° de documento o apellido). Lista «Huésped N · Escaneado/Pendiente» → «Escanear siguiente». Respaldo: «Ingresar datos a mano». Sin reserva → «Registrar sin reserva» (alta manual precargada).
2. **0.2 Coincidencia con Epic Lodge** (`/checkin/match`): huéspedes, nacionalidad, habitación, estadía, programa, agencia, n° de reserva y preferencias de la agencia («Confirmar con el huésped»). «Datos no coinciden» → revisar con recepción (ficha). «Confirmar y enviar al guía» aplica los pasaportes y hace el check-in.
> **Inicio y envío al guía (dic-2026):** tras el login, recepción ve **solo las llegadas del día** (reservas de la hoja cuyo check-in es hoy, con los nombres de la hoja); no hay lista «En el hotel» y el histórico está en Menú → «Histórico». Cada tarjeta muestra su estado: «Pendiente», «Check-in listo», «En la bandeja de guías» o «Asignada a Andrés». «Confirmar y enviar al guía» abre «¿Quién completa la ficha?»: **Dejar en la bandeja de guías** (la toma el primer guía disponible) o **Asignar a un guía** (lista de guías con sus fichas en curso). Al enviar, el inicio confirma «Familia Miller quedó en la bandeja de guías.» / «Andrés recibió la ficha de Familia Miller.». Se guarda en `stays/{id}.handoff` (`guideId`, `guideName`, `sentBy`, `sentAt`; sin `guideId` = bandeja).
>
> **Permisos por rol (RBAC):** `StaffPermission` en `core` define qué ve cada rol. Recepción: llegadas, check-in y envío al guía. Administración: lo mismo + Menú → «Actividades y guías» (crear/editar). Las rutas `/catalog…` redirigen al inicio sin permiso y las reglas de Firestore solo dejan escribir actividades y guías a `admin`.
> **Grupos y familias (dic-2026):** los pasos 1 y 2 muestran arriba el selector `Todos (N) · Sarah · Jan · …`. Por defecto está en **Todos** y lo marcado se aplica al grupo (ficha común). Al tocar a una persona se edita su ficha; al cambiar algo queda **personalizada** (chip con «•») y «Igual al grupo» la descarta. Así una familia se registra casi tan rápido como una persona.

3. **0.3 Activity Planning 1/3 · Seguridad y nivel**: restricciones físicas y médicas; alimentarias (Vegetariano, Vegano, Sin gluten, Sin lactosa, Alergias, No bebe alcohol, Otro + «especifica cuál», obligatorio); fitness (Activo/Medio/Principiante); experiencia outdoor (Profesional/Media/Principiante).
4. **0.4 Activity Planning 2/3 · Intereses**: selección múltiple, incluye «Actividades de nieve» (reemplaza randonee y raquetas) y «Experiencia cultural». Ascenso Volcán Villarrica muestra aviso de modalidad/tarifa.
5. **0.5 Activity Planning 3/3 · Plan por día**: chips Día 1…N, actividades del día en orden, «+ Agregar excursión» (programa con el día preseleccionado), checkbox «Firmó el documento de responsabilidad» (requisito para el QR). **El titular firma por todo el grupo** (una sola firma). Cada actividad es por defecto de **todo el grupo**; al tocarla se eligen los participantes (p. ej. papá e hijo hacen rafting y mamá va a las termas). En «+ Agregar excursión» también se eligen participantes; el traslape solo se valida entre actividades que comparten participantes.
6. **0.6 QR por huésped**: habitación · fechas, nombres, selector de persona (ícono de teléfono verde = ya usa la app), QR opaco de un solo uso **ligado a esa persona**, «Enviar link por email», «Mostrar QR a <nombre>» (pantalla completa). Cada huésped escanea su QR → Tramo 1; la app sabe quién es (`guestId`) y le muestra solo sus actividades (las de todo el grupo + las suyas). Recepción ve quién de la reserva ya está usando la app.

Pendiente fuera de alcance: integración real con Epic Lodge (hoy la reserva vive en `stays`) y envío a la tablet de la habitación.
