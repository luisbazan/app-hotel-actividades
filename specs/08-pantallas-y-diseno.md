# 08 — Pantallas y sistema de diseño

Fuente: `design/guest/pantallas Mockup _ P1.pdf` — mockups Vira Vira
(demo, imágenes generadas con IA referenciales: reemplazar por fotos
reales del lodge). Colores, tipografía y esqueleto = tal cual el mockup.

## Inventario de pantallas (guest app, P1)

| # | Pantalla | Contenido clave | RF |
|---|---|---|---|
| P0 | **Registro** *(propuesta, sin mockup formal)* | Primer uso o token vencido: bienvenida + selector idioma ES/EN/PT + CTA "Escanear código de registro" que abre el escáner (reutiliza estructura de P5) · estados: escaneando → validando → OK→Hoy / error (QR inválido, expirado o usado) · nota "pide tu código en recepción" | RF-H1/2 |
| P1 | **Home "Hoy"** | Header logo 6BEYOND (botón "Stay Key" **descartado** por cambio de alcance) · fecha/clima · badge "Guardado sin señal" · tarjeta "A continuación en Xh" con checklist "Llevo" (n de N), guía, Detalles · accesos Mapa sin señal/Llamar/Ayuda · "Más tarde" agenda · card Fundación · bottom nav | RF-H5 |
| P2 | **Detalle actividad** | Tag "HOY · ACTIVIDAD GUIADA" · nombre, rango horario, duración, km, dificultad · aviso "Nuevo horario" destacado · punto de encuentro · clima a la hora · "TU GUÍA" → perfil · "QUÉ LLEVAR" checklist · CTA "Comenzar actividad" · nota "disponible sin señal" | RF-H6/7 |
| P3 | **Feedback (prompt)** | "¿Cómo estuvo tu {actividad}, {nombre}?" · Malo/Regular/Bueno/Excelente con íconos · "Solo un toque" | RF-H18 |
| P4 | **Impacto / fundación** | "Qué bueno que te encantó" · Fundación Wild Impact · texto impacto · Donar / Ahora no · link historia | RF-H19 |
| P5 | **Escáner** | "Escanear código" · frame QR sobre foto de poste · "Apunta a un código del lodge o del sendero" · "Funciona sin señal" · (botón "Mostrar mi Stay Key" **descartado**) — mismo componente se reutiliza en P0 para el QR de registro | RF-H11 |
| P6 | **Trek activo (Home EN CURSO)** | "Disfruta el trekking" · EN CURSO · Paso N de M · siguiente etapa+hora · transcurrido · ETA · "Abrir ruta" | RF-H8 |
| P7 | **Perfil del guía** | Foto, nombre, años, especialidad, idiomas · "Escribir a Andrés" / "Base del lodge" · Itinerario por etapas con horas · "Ver ruta" | RF-H9/H14 |
| P8 | **Donación: montos** | Elige aporte $10/$25/$50/$100/otro · cómo pagar: "Cargar a mi habitación" vs "Tarjeta o Apple/Google Pay" · "Donar $X" | RF-H20 |
| P9 | **Punto de control escaneado** | "PUNTO DE CONTROL · Punto 2 · Cruce del río" · actividad + hora · "Guardado en tu teléfono… apenas haya señal" · Volver a la ruta / Escanear otro | RF-H12 |
| P10 | **Home post-actividad** | "Bienvenida de vuelta" · ¿CÓMO ESTUVO? terminó HH:MM · rating inline 1-tap | RF-H18 |
| P11 | **Gracias / recibo** | "Gracias, {nombre}" · impacto del monto · Monto / Pagado con / Recibo · "Volver a mi día" · compartir | RF-H20 |

Pantallas derivadas pendientes de mockup (se construyen con el mismo
lenguaje visual): registro P0, "Mi estadía" (itinerario completo por
día), chat guía/base, "Lodge" (info del hotel), lista de
donaciones/impacto.

Staff app: sin mockup aún — mismos tokens, densidad más utilitaria.

## Tokens de diseño (a extraer hacia `design_system`)

| Token | Valor (aprox., confirmar contra Figma) |
|---|---|
| `color.background` | crema `#F5F0E6`-ish (fondo cálido) |
| `color.primary` | verde bosque oscuro `#1F3D2B`-ish (cards, CTAs, headers de trek) |
| `color.onPrimary` | crema/blanco hueso |
| `color.surface` | blanco |
| `color.accent` | dorado mostaza suave (badge "Nuevo horario") |
| `typography.display` | serif elegante para titulares ("Buenos días, Sarah") |
| `typography.body` | sans limpia para datos/labels |
| `radius` | cards con radio medio-alto, chips pill |
| `elevation` | baja; sombras suaves |
| Bottom nav | 4 ítems: Hoy · Mi estadía · Impacto · Lodge, ícono+label |

Iconos: outline fino, consistente. Estados offline siempre visibles
("Guardado sin señal", "Funciona sin señal").

## Reglas de UI extraídas del mockup

- Toda acción que funciona offline lo dice explícitamente.
- Cambios de horario = badge de aviso, nunca silencioso.
- Feedback siempre 1-tap; sin formulario obligatorio.
- Nombre del huésped en saludos y confirmaciones (personalización).
