# Specs — App Hotel Actividades

Este proyecto se desarrolla con **Spec-Driven Development (SDD)**: primero se
escriben y aprueban las especificaciones, luego se implementa. Ningún código
de producción se escribe sin una spec que lo respalde.

## Proceso

1. **Specify** — Los documentos de este directorio describen QUÉ se construye
   y POR QUÉ (nunca detalles de implementación innecesarios en las specs de
   producto; la arquitectura va en `04-arquitectura.md`).
2. **Review** — El stakeholder revisa y aprueba las specs. Cambios = editar
   la spec, no el código.
3. **Plan** — A partir de las specs aprobadas se genera el plan técnico y las
   tareas de implementación.
4. **Implement** — Cada feature se implementa siguiendo su spec y sus
   criterios de aceptación.
5. **Verify** — Se verifica contra los criterios de aceptación definidos en
   `07-historias-y-criterios.md`.

## Índice de documentos

| Doc | Contenido |
|---|---|
| `01-vision-y-alcance.md` | Problema, objetivos, actores, alcance y exclusiones |
| `02-requisitos.md` | Requisitos funcionales (RF) y no funcionales (RNF) |
| `03-flujos.md` | Flujos de usuario: huésped y recepcionista |
| `04-arquitectura.md` | Clean Architecture, estructura del monorepo, patrones |
| `05-modelo-de-datos.md` | Entidades de dominio y esquema Firestore |
| `06-firebase-y-backend.md` | Servicios Firebase requeridos y estrategia de desacople |
| `07-historias-y-criterios.md` | Historias de usuario con criterios de aceptación |
| `08-pantallas-y-diseno.md` | Inventario de pantallas del mockup + tokens de diseño |

## Diseño

Las capturas de Figma de referencia viven en `design/` (fuera de `specs/`).
Figma original: *Vira Vira – Wireframes demo (Propuesta C)*.

## Estado

- [x] Estructura creada
- [x] Specs redactadas (v2: flujo detallado + mockup P1)
- [x] Mockup P1 recibido (`design/guest/`) — faltan pantallas staff y tokens exactos de Figma
- [x] Specs aprobadas por stakeholder (v3: sin Stay Key, registro por QR admin)
- [x] Plan de implementación generado → `09-plan-implementacion.md`

admin@viravira.cl / ViraVira-2025 
guia@viravira.cl / Guia-2025
andres.marcelo@viravira.cl / 41286130
sofia.retamal@viravira.cl / 41286130