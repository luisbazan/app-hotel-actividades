# 02 — Requisitos

Convención: **RF-x** funcional, **RNF-x** no funcional.
Prioridad: `M` MVP, `S` deseable en MVP si sobra tiempo, `F2` fase 2.

## RF — App huésped

### Acceso e identidad

| ID | Requisito | Pri |
|---|---|---|
| RF-H1 | Pantalla de **registro** al primer uso de la app: el huésped escanea el QR generado por la app administrativa (token ligado a su estadía ya cargada por staff). Sin formularios ni contraseñas. | M |
| RF-H2 | Si el token de sesión vence durante la estadía, la app vuelve a la pantalla de registro para escanear un nuevo QR administrativo. | M |
| RF-H3 | Sesión persistida localmente; mientras el token esté vigente, al reabrir entra directo a "Hoy". | M |
| RF-H4 | Selección/detección de idioma ES / EN / PT al primer uso; cambiable después. | M |

### Itinerario y actividad

| ID | Requisito | Pri |
|---|---|---|
| RF-H5 | Home "Hoy": saludo, fecha/clima, próxima actividad con cuenta regresiva, checklist "Qué llevar" marcable, guía asignado, agenda "Más tarde". | M |
| RF-H6 | Detalle de actividad: horario, duración, distancia, dificultad, punto de encuentro, clima, guía, qué llevar, botón "Comenzar actividad". | M |
| RF-H7 | Aviso de cambios: si recepción/coordinador mueve un horario, se muestra destacado en el detalle ("Nuevo horario: se movió una hora…") y llega push. | M |
| RF-H8 | Trek activo: paso actual ("Paso 2 de 4"), siguiente etapa con hora, tiempo transcurrido, ETA al siguiente paso, "Abrir ruta". | M |
| RF-H9 | Perfil del guía: foto, años de experiencia, especialidad, idiomas, itinerario de la actividad por etapas. | M |
| RF-H10 | Itinerario y datos del trek disponibles **sin señal** (cache local). | M |

### Escáner y puntos de control

| ID | Requisito | Pri |
|---|---|---|
| RF-H11 | Escanear códigos del lodge/sendero: puntos de control, menús, inscripciones. Funciona **sin señal**. | M |
| RF-H12 | Punto de control escaneado: muestra nombre, actividad y hora; se guarda local y sincroniza a la nube cuando hay señal (con aviso "tu guía y el lodge lo verán apenas haya señal"). | M |
| RF-H13 | Otros tipos de código (menú, info) se resuelven según su tipo. | S |

### Comunicación

| ID | Requisito | Pri |
|---|---|---|
| RF-H14 | Botones "Escribir a [guía]" y "Base del lodge": mensajería directa con cola offline. | M |
| RF-H15 | Accesos rápidos "Llamar" (teléfono nativo al lodge) y "Ayuda". | M |
| RF-H16 | Push notifications de cambios de itinerario cuando hay cobertura. | M |
| RF-H17 | Botón SOS: SMS nativo con coordenadas GPS al número del hotel, adjunta alergias y contacto de emergencia. | F2 |

### Feedback e impacto

| ID | Requisito | Pri |
|---|---|---|
| RF-H18 | Al terminar actividad: pregunta 1-tap Malo/Regular/Bueno/Excelente; también accesible inline en Home ("¿Cómo estuvo?"). | M |
| RF-H19 | Sección Impacto (Fundación Wild Impact): historia, dato de impacto, donación con montos sugeridos + otro monto. | M |
| RF-H20 | Pago de donación: "Cargar a mi habitación" (sin formularios) o tarjeta/Apple/Google Pay (requiere conexión). Comprobante y recibo por email. | M* |
| RF-H21 | Mapa sin señal (MBTiles), rutas GPX/KML, tracking GPS en vivo. | F2 |
| RF-H22 | Video flyover 3D del trek completado. | F2 |

\* RF-H20 tarjeta: depende de gateway de pago (ver supuestos en `01`).

## RF — App equipo (staff, con roles)

| ID | Requisito | Pri | Rol |
|---|---|---|---|
| RF-S1 | Login staff (email/password); acceso solo a usuarios con rol. | M | todos |
| RF-S2 | Check-in: crear cuenta del huésped + estadía; entregar acceso digital (link/QR). | M | recepción |
| RF-S3 | Registrar/editar perfil: alergias, restricciones de comida, gustos, **contacto de emergencia**, notas. | M | recepción |
| RF-S4 | Generar QR de registro para la estadía (mostrar en pantalla para que el huésped lo escanee); regenerar/invalidar si vence o se compromete. | M | recepción |
| RF-S5 | Catálogo de actividades + asignar guía–grupo a una actividad de la estadía. | M | coordinador |
| RF-S6 | Definir etapas de la actividad (nombre, descripción, hora, orden). | M | coordinador |
| RF-S7 | Modificar horarios/etapas: genera aviso al huésped (push + destacado en app) y queda en audit log. | M | coordinador |
| RF-S8 | Vista "trek activo": grupo asignado, paso actual, checkpoints escaneados por el grupo (sync), perfil médico resumido del grupo. | M | guía |
| RF-S9 | Reportes de feedback en tiempo real (promedio por actividad/guía, volumen). | M | administración |
| RF-S10 | Reporte de donaciones (monto, medio de pago, período). | S | administración |
| RF-S11 | Ver/gestionar cola de mensajes con huéspedes (chat base del lodge). | M | recepción/coord. |
| RF-S12 | Botón SOS en app del guía (mismo SMS con coordenadas). | F2 | guía |

## RNF

| ID | Requisito | Pri |
|---|---|---|
| RNF-1 | **Independencia de backend**: `domain`/`presentation` sin imports de Firebase; cambio de backend solo toca `data`. | M |
| RNF-2 | Clean Architecture + SOLID + DI; patrones documentados en `04`. | M |
| RNF-3 | Una base de código Flutter (Android + iOS) por app. | M |
| RNF-4 | QR de registro = token opaco ≥128 bits de vida corta; nunca datos sensibles ni IDs crudos. | M |
| RNF-5 | Perfil médico protegido: lo ven staff autorizado y el propio huésped; el guía solo lo resumido de su grupo. | M |
| RNF-6 | **Offline-first en terreno**: itinerario, checkpoints, mensajes y scans funcionan sin conexión y sincronizan al recuperar señal. | M |
| RNF-7 | i18n: todos los strings externalizados; ES/EN/PT completos en MVP; el contenido del hotel (actividades) se muestra en el idioma del huésped. | M |
| RNF-8 | Audit log: asignaciones, cambios de itinerario, estados — con quién/cuándo. | M |
| RNF-9 | Itinerario visible < 2 s tras abrir (cacheado); sync en segundo plano. | S |
| RNF-10 | Crash reporting + analytics. | S |
| RNF-11 | Monorepo: paquetes compartidos (domain, adaptadores, design system) entre las dos apps. | M |
