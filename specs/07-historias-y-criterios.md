# 07 — Historias de usuario y criterios de aceptación

Criterios en Gherkin. Mapean a RF de `02`.

## App huésped

### HU-1: Registro por QR administrativo (RF-H1..H4)
**Como** huésped, **quiero** registrarme escaneando el QR que me muestra
recepción, **para** acceder sin formularios ni contraseña.

- **Dado** que recepción hizo mi check-in y generó un QR de registro
  - **Cuando** abro la app por primera vez
  - **Entonces** elijo mi idioma (ES/EN/PT), llego a la pantalla de
    registro y al escanear el QR entro a "Hoy" con mi estadía vinculada.
- **Dado** un QR inválido, usado o expirado
  - **Cuando** lo escaneo
  - **Entonces** veo un error claro y puedo reintentar o pedir a
    recepción un nuevo QR.
- **Dado** que mi token venció durante la estadía
  - **Cuando** abro la app
  - **Entonces** vuelvo a la pantalla de registro y me vinculo de nuevo
    escaneando un QR regenerado por recepción.

### HU-2: Home "Hoy" y detalle (RF-H5..H7)
**Como** huésped, **quiero** ver qué sigue en mi día, **para** estar a
tiempo y preparado.

- **Dado** una actividad próxima
  - **Cuando** abro "Hoy"
  - **Entonces** veo cuenta regresiva, punto de encuentro, checklist
    "Llevo" marcable, guía y agenda "Más tarde".
- **Dado** que coordinación movió el horario
  - **Cuando** abro el detalle
  - **Entonces** veo el aviso "Nuevo horario" destacado con el motivo, y
    recibí push si había cobertura.

### HU-3: Trek activo (RF-H8)
**Como** huésped, **quiero** ver el progreso de mi actividad en curso,
**para** seguir el ritmo del grupo.

- **Dado** una actividad "Comenzar actividad" iniciada
  - **Cuando** veo Home
  - **Entonces** muestra "Paso N de M", siguiente etapa con hora,
    tiempo transcurrido y ETA.

### HU-4: Checkpoints sin señal (RF-H10..H12, RNF-6)
**Como** huésped, **quiero** escanear puntos de control en el sendero,
**para** registrar mi paso aunque no haya señal.

- **Dado** el teléfono sin conexión
  - **Cuando** escaneo el código del punto 2
  - **Entonces** veo la confirmación (nombre, actividad, hora) y el
    aviso "guardado en tu teléfono, el lodge lo verá al haber señal".
- **Dado** que recupero conexión
  - **Cuando** la app sincroniza
  - **Entonces** el scan aparece con la hora real del escaneo y el guía
    lo ve en su trek activo.

### HU-5: Canal directo (RF-H14..H16)
**Como** huésped, **quiero** escribir a mi guía o a la base del lodge,
**para** resolver dudas sin bajar a recepción.

- **Dado** sin señal → mensaje queda en cola y se marca como pendiente.
- **Dado** con señal → mensaje entregado; push al destinatario.
- **Dado** "Llamar" → abre marcador nativo con el número del lodge.

### HU-6: Feedback 1-tap (RF-H18)
**Como** huésped, **quiero** calificar en ~3 segundos, **para** que el
hotel mejore sin hacerme llenar formularios.

- **Dado** actividad terminada → prompt Malo/Regular/Bueno/Excelente.
- **Dado** que elegí "Excelente" → se me invita a donar a la fundación.
- El resultado aparece en reportes de administración.

### HU-7: Donación (RF-H19/H20)
**Como** huésped, **quiero** donar a la fundación desde la app, **para**
proteger el lugar que recorrí.

- **Dado** "Cargar a mi habitación" → se registra el compromiso sin
  formularios; recibo confirmación y recibo por email.
- **Dado** tarjeta/wallet sin conexión → opción deshabilitada con aviso.

## App equipo (staff)

### HU-8: Check-in y perfil (RF-S1..S4)
**Como** recepcionista, **quiero** crear la cuenta del huésped y su
perfil, **para** personalizar su estadía.

> Tramo 0 (nov-2026): el flujo de recepción es pasaporte (MRZ) → reserva → Activity Planning 1-3 → firma → QR; ver `03-flujos.md` F0.

- **Dado** datos de la reserva → creo estadía → emitir acceso digital.
- **Dado** el huésped frente a mí → registro alergias, contacto de
  emergencia, preferencias → quedan con `updatedBy` = mi uid.
- **Dado** una estadía `checkedIn` → genero QR de registro → el huésped
  lo escanea y queda vinculado; puedo regenerarlo si vence.
- **Dado** una reserva de varios huéspedes (familia o amigos) → en
  Activity Planning 1 y 2 lleno una vez en «Todos» → aplica a todos;
  toco a una persona y cambio solo lo que difiere → queda personalizada.
- **Dado** el plan por día → cada actividad es de todo el grupo por
  defecto → puedo dejar solo a algunos participantes.
- **Dado** que el titular firma el documento de responsabilidad → la
  firma cubre a todo el grupo.
- **Dado** el paso 0.6 → genero un QR por persona → cada huésped lo
  escanea en su teléfono → su app muestra su nombre y solo sus
  actividades, y en recepción veo quién ya usa la app.

### HU-9: Asignación guía–grupo (RF-S5..S7)
**Como** coordinador, **quiero** asignar guía–grupo y etapas, **para**
armar el itinerario.

- **Dado** una actividad del catálogo → asigno guía, grupo y etapas →
  el huésped ve la actividad con su guía.
- **Dado** un cambio de horario → el huésped recibe push + aviso
  destacado; el cambio queda en audit log.

### HU-10: Trek activo del guía (RF-S8)
**Como** guía, **quiero** ver mi grupo y su progreso, **para** llevar el
trek con seguridad.

- **Dado** mi actividad en curso → veo grupo, paso actual, checkpoints
  sincronizados del grupo y resumen médico (alergias/emergencia).

### HU-11: Reportes (RF-S9/S10)
**Como** administración, **quiero** ver feedback y donaciones en tiempo
real, **para** medir la experiencia.

## Verificación transversal

- **RNF-1**: grep — cero imports `firebase_*`/`cloud_*` en `domain/` y
  `presentation/`.
- **RNF-4**: payload de QR = token aleatorio ≥128 bits, sin stayId ni
  datos personales.
- **RNF-6**: modo avión → itinerario, checkpoints y mensajería funcionan
  localmente; al reconectar, sync sin pérdida.
- **RNF-7**: cambiar idioma ES→EN→PT cambia toda la UI sin restart.
- **RNF-8**: todo cambio de asignación/horario/estado genera AuditEvent
  con actor y timestamp.
