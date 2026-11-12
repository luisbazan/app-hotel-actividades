# 05 — Modelo de datos

> Actualizado al flujo detallado. Dominio = lo que las apps conocen;
> Firestore = detalle del adaptador actual.

## Entidades de dominio

### Guest
```
id, stayId, fullName, documentId, email?, phone?,
preferredLanguage: 'es' | 'en' | 'pt'
```

### Stay (estadía)
```
id, hotelId, reservationCode, roomNumber?, guest: Guest,
checkIn, checkOut, status: pending|checkedIn|checkedOut,
profile: GuestProfile
```

### GuestProfile (recepción + médico)
```
allergies: List<String>
foodRestrictions: List<String>
preferences: List<String>
emergencyContact: { name, phone, relationship }
medicalNotes: String          # visible solo staff autorizado
notes: String                 # texto libre staff
updatedAt, updatedBy
```

### LinkToken (QR de registro generado por recepción)
```
token: String                 # opaco, viaja en el QR que muestra staff
stayId, issuedBy, issuedAt, expiresAt,
consumedAt?, revoked
```

### Guide
```
id, staffUid, displayName, photoUrl,
yearsExperience, specialty, languages: List<String>, bio
```

### Activity (catálogo)
```
id, hotelId, name, description, meetingPoint,
durationMinutes, distanceKm, difficulty: easy|moderate|hard,
whatToBring: List<String>, imageUrl?, isActive
i18n: { name, description } por idioma (RNF-7)
```

### ScheduledActivity (actividad de una estadía)
```
id, stayId, activity: Activity,
guide: Guide, groupId: String,
scheduledStart, scheduledEnd, meetingPoint,
status: pending|confirmed|inProgress|done|cancelled,
stages: List<ActivityStage>,
changeNotice?: { message, changedBy, changedAt }   # RF-H7
```

### ActivityStage (etapa del trek)
```
order, name, description, scheduledTime, pointOfInterest?
```

### Checkpoint / CheckpointScan
```
Checkpoint: id, hotelId, code (el valor del QR físico), kind:
            trailCheckpoint|menu|signup|info, label, activityId?
CheckpointScan: id, stayId, guestId, checkpointCode,
            scannedAt (hora local del dispositivo), syncedAt?,
            scheduledActivityId?
```

### Message (canal directo)
```
id, stayId, thread: guide|lodge, senderRole: guest|staff,
senderId, text, createdAt, queuedOffline: bool, deliveredAt?
```

### Feedback
```
id, stayId, scheduledActivityId, rating: poor|neutral|good|excellent,
comment?, createdAt
```

### Donation
```
id, stayId, foundationId, amount, currency,
method: roomCharge|card, status: pledged|paid|failed,
receiptEmail?, createdAt
```

### StaffUser
```
uid, email, displayName, hotelId,
role: reception|coordinator|guide|admin
```

### AuditEvent (RNF-8)
```
id, hotelId, actorUid, action, targetType, targetId,
payload diff, createdAt
```

## Esquema Firestore (adaptador `data_firebase`)

```
staff/{uid}                        # roles del equipo: {hotelId, role,
                                   #   displayName, email} — leído por rules

hotels/{hotelId}
  activities/{activityId}          # catálogo con i18n
  checkpoints/{checkpointId}       # códigos físicos del lodge
  staff/{id}                       # perfiles públicos de guías
  foundations/{foundationId}       # Fundación Wild Impact

stays/{stayId}
  hotelId, reservationCode, roomNumber, checkIn, checkOut, status
  guest { fullName, documentId, email, phone, preferredLanguage }
  linkedGuests { <uidAnonimo>: true }    # vínculo huésped↔estadía (MVP)
  profile { allergies[], foodRestrictions[], preferences[],
            emergencyContact{}, medicalNotes, notes, updatedAt, updatedBy }
  activities/{scheduledActivityId}          # subcolección
    activityId, guideId, groupId, scheduledStart, scheduledEnd,
    meetingPoint, status, changeNotice{}
    stages/{stageId}                        # o array embebido
  scans/{scanId}                            # checkpoints del huésped
  messages/{messageId}                      # canal directo
  feedback/{feedbackId}
  donations/{donationId}

linkTokens/{token}                 # doc id = token del QR de registro
  stayId, issuedBy, issuedAt, expiresAt, consumedAt, consumedBy, revoked

groups/{groupId}                   # grupo guía–huéspedes del trek
  scheduledActivityId, guideId, guestStayIds[], status

auditLog/{eventId}

guestDevices/{deviceId}            # vínculo dispositivo ↔ estadía + fcmToken
```

Notas:
- **MVP sin Functions**: el canje del QR lo hace el cliente validado por
  rules — `get` solo si vigente/no consumido/no revocado; update solo
  `consumedAt + consumedBy = uid anónimo`; luego escribe
  `stay.linkedGuests[uid]=true` (su único update permitido). `list` en
  `linkTokens` está denegado (anti-enumeración; token de 192 bits).
- `stages` puede embeberse (4-6 etapas típicas) — decidir en
  implementación; el contrato de dominio no cambia.
- `scans` se escribe al sincronizar con `scannedAt` del dispositivo —
  preserva la hora real del escaneo offline.
- `groups` permite al guía leer su trek activo y a coordinación la
  asignación guía–grupo.

## Reglas de acceso (semántica)

| Recurso | Huésped | Guía | Recepción/Coord | Admin |
|---|---|---|---|---|
| su `stay` + `activities` | lectura | lectura (su grupo) | RW | RW |
| `profile` (alergias/contacto) | lectura | lectura resumida de su grupo | RW | R |
| `scans`, `messages`, `feedback` | escribe/lee propios | lee de su grupo | RW | R |
| `donations` | escribe | — | R | R |
| `linkTokens` | get si vigente + consume (rules) | — | emitir/regenerar | — |
| `hotels/*/activities,checkpoints` | lectura | lectura | RW catálogo | R |
| `staff`, `groups` | — | lee su grupo | RW | RW |
| `auditLog` | — | — | escribe | R |

En fase 2 (Functions) el canje vuelve a ser server-side: `redeemLinkToken`
valida y emite custom token ligado al `stayId` — el dominio y las vistas
no cambian, solo el adaptador.
