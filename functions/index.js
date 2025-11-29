const functions = require("firebase-functions");
const admin = require("firebase-admin");
const { v4: uuidv4 } = require("uuid");

admin.initializeApp();
const db = admin.firestore();

const THRESHOLD = 5;
const TOKEN_TTL_SECONDS = 45;

// Panel: generuje krótko ważny token
exports.getPanelToken = functions.https.onRequest(async (req, res) => {
    try {
        const now = admin.firestore.Timestamp.now();
        const exp = admin.firestore.Timestamp.fromMillis(
            now.toMillis() + TOKEN_TTL_SECONDS * 1000
        );
        const token = uuidv4();

        await db.collection("qrTokens").doc(token).set({
            type: "earn",
            createdAt: now,
            exp,
            used: false,
        });

        res.set("Cache-Control", "no-store");
        res.json({ token, exp: exp.toMillis() });
    } catch (e) {
        console.error(e);
        res.status(500).json({ error: "internal" });
    }
});

// App: zużywa token → przyznaje pieczątkę
exports.earn = functions.https.onCall(async (data, context) => {
    const token = (data && data.token) || "";
    const userId = (data && data.userId) || "";
    if (!token || !userId) {
        throw new functions.https.HttpsError("invalid-argument", "token and userId required");
    }

    const tokenRef = db.collection("qrTokens").doc(token);
    const cardRef = db.collection("stampCards").doc(userId);

    return await db.runTransaction(async (trx) => {
        const tSnap = await trx.get(tokenRef);
        if (!tSnap.exists) throw new functions.https.HttpsError("not-found", "token not found");
        const t = tSnap.data();
        const now = admin.firestore.Timestamp.now();
        if (t.used) throw new functions.https.HttpsError("failed-precondition", "token already used");
        if (t.exp.toMillis() < now.toMillis()) throw new functions.https.HttpsError("deadline-exceeded", "token expired");

        trx.update(tokenRef, { used: true, usedBy: userId, usedAt: now });

        const cSnap = await trx.get(cardRef);
        let current = cSnap.exists ? (cSnap.data().currentStamps || 0) : 0;
        current = Math.min(current + 1, THRESHOLD);

        trx.set(cardRef, {
            userId,
            currentStamps: current,
            threshold: THRESHOLD,
            updatedAt: now,
        }, { merge: true });

        return { newStampCount: current, threshold: THRESHOLD, rewardUnlocked: current >= THRESHOLD };
    });
});
