import { initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";
import { randomBytes } from "crypto";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { onDocumentUpdated } from "firebase-functions/v2/firestore";

initializeApp();
const db = getFirestore();

const TOKEN_TTL_HOURS = 24;
const SESSION_TTL_DAYS = 7;

function staffClaim(ctx: { auth?: { token: Record<string, unknown> } }) {
  const role = ctx.auth?.token?.["role"];
  const hotelId = ctx.auth?.token?.["hotelId"];
  if (typeof role !== "string" || typeof hotelId !== "string") {
    throw new HttpsError("permission-denied", "Solo staff.");
  }
  return { role, hotelId };
}

// ── generateLinkToken (recepción) ────────────────────────────────
// Crea el token opaco del QR de registro para una estadía checkedIn.
export const generateLinkToken = onCall(async (req) => {
  const { role, hotelId } = staffClaim(req);
  if (!["reception", "coordinator", "admin"].includes(role)) {
    throw new HttpsError("permission-denied", "Rol sin permiso.");
  }
  const stayId = req.data?.stayId as string | undefined;
  if (!stayId) throw new HttpsError("invalid-argument", "stayId requerido.");

  const stay = await db.collection("stays").doc(stayId).get();
  if (!stay.exists || stay.data()?.hotelId !== hotelId) {
    throw new HttpsError("not-found", "Estadía no encontrada.");
  }

  const token = randomBytes(24).toString("base64url"); // 192 bits
  const expiresAt = new Date(Date.now() + TOKEN_TTL_HOURS * 3600e3);

  // Revoca tokens previos vigentes de la misma estadía.
  const prev = await db
    .collection("linkTokens")
    .where("stayId", "==", stayId)
    .where("revoked", "==", false)
    .get();
  const batch = db.batch();
  prev.docs.forEach((d) => batch.update(d.ref, { revoked: true }));
  batch.set(db.collection("linkTokens").doc(token), {
    stayId,
    issuedBy: req.auth!.uid,
    issuedAt: FieldValue.serverTimestamp(),
    expiresAt,
    consumedAt: null,
    revoked: false,
  });
  await batch.commit();

  return { token, expiresAt: expiresAt.toISOString() };
});

// ── redeemLinkToken (huésped) ────────────────────────────────────
// Canjea el QR escaneado por un custom token con claim stayId.
export const redeemLinkToken = onCall(async (req) => {
  const token = req.data?.token as string | undefined;
  if (!token) throw new HttpsError("invalid-argument", "token requerido.");

  const ref = db.collection("linkTokens").doc(token);
  const doc = await ref.get();
  if (!doc.exists) throw new HttpsError("not-found", "Código inválido.");

  const t = doc.data()!;
  if (t.revoked) throw new HttpsError("failed-precondition", "Código revocado.");
  if (t.consumedAt) throw new HttpsError("already-exists", "Código ya usado.");
  if (t.expiresAt.toDate() < new Date()) {
    throw new HttpsError("deadline-exceeded", "Código expirado.");
  }

  const stay = await db.collection("stays").doc(t.stayId).get();
  if (!stay.exists) throw new HttpsError("not-found", "Estadía no existe.");
  const guestName =
    (stay.data()?.guest?.fullName as string | undefined)?.split(" ")[0] ?? "";

  const sessionDays = SESSION_TTL_DAYS;
  const expiresAt = new Date(Date.now() + sessionDays * 86400e3);
  const customToken = await getAuth().createCustomToken(`guest-${t.stayId}`, {
    stayId: t.stayId,
    kind: "guest",
  });

  await ref.update({
    consumedAt: FieldValue.serverTimestamp(),
    deviceHint: req.rawRequest?.ip ?? null,
  });

  return {
    customToken,
    stayId: t.stayId,
    guestName,
    expiresAt: expiresAt.toISOString(),
  };
});

// ── revokeLinkToken (recepción) ──────────────────────────────────
export const revokeLinkToken = onCall(async (req) => {
  const { role } = staffClaim(req);
  if (!["reception", "coordinator", "admin"].includes(role)) {
    throw new HttpsError("permission-denied", "Rol sin permiso.");
  }
  const token = req.data?.token as string | undefined;
  if (!token) throw new HttpsError("invalid-argument", "token requerido.");
  await db.collection("linkTokens").doc(token).update({ revoked: true });
  return { ok: true };
});

// ── notifyItineraryChange (trigger → FCM) ────────────────────────
// Cuando cambia scheduledStart o aparece changeNotice, notifica a los
// dispositivos del huésped registrados en guestDevices.
export const notifyItineraryChange = onDocumentUpdated(
  "stays/{stayId}/activities/{activityId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;

    const changed =
      before.scheduledStart?.toMillis?.() !==
        after.scheduledStart?.toMillis?.() ||
      JSON.stringify(before.changeNotice ?? null) !==
        JSON.stringify(after.changeNotice ?? null);
    if (!changed) return;

    const stayId = event.params.stayId;
    const devices = await db
      .collection("guestDevices")
      .where("stayId", "==", stayId)
      .get();
    const tokens = devices.docs
      .map((d) => d.data().fcmToken as string | undefined)
      .filter((t): t is string => !!t);
    if (tokens.length === 0) return;

    await getMessaging().sendEachForMulticast({
      tokens,
      data: {
        type: "itinerary_change",
        stayId,
        scheduledActivityId: event.params.activityId,
      },
    });
  },
);

// ── setStaffClaims (admin) ───────────────────────────────────────
// Asigna claims {role, hotelId} a un usuario staff. Llamar una vez por
// miembro del equipo desde una cuenta admin.
export const setStaffClaims = onCall(async (req) => {
  const { role } = staffClaim(req);
  if (role !== "admin") {
    throw new HttpsError("permission-denied", "Solo admin.");
  }
  const { uid, staffRole, hotelId } = req.data ?? {};
  if (!uid || !staffRole || !hotelId) {
    throw new HttpsError("invalid-argument", "uid, staffRole, hotelId requeridos.");
  }
  await getAuth().setCustomUserClaims(uid, {
    role: staffRole,
    hotelId,
  });
  return { ok: true };
});
