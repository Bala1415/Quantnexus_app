"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.deleteMyAccount = exports.downloadMyData = exports.recordDpdpConsent = void 0;
exports.enforceRateLimit = enforceRateLimit;
const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");
/**
 * Simple Firestore-backed rate limiter for OTP, AI, and payment endpoints.
 */
async function enforceRateLimit(uid, bucket, maxRequestsPerMinute) {
    const db = admin.firestore();
    const minuteKey = Math.floor(Date.now() / 60000);
    const ref = db.collection('rate_limits').doc(`${uid}_${bucket}_${minuteKey}`);
    const snap = await ref.get();
    const count = Number(snap.data()?.count || 0);
    if (count >= maxRequestsPerMinute) {
        throw new functions.https.HttpsError('resource-exhausted', `Rate limit exceeded for ${bucket}. Try again in a minute.`);
    }
    await ref.set({ count: count + 1, updatedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
}
/**
 * India DPDP Act: Record explicit user consent with server timestamp.
 */
exports.recordDpdpConsent = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const db = admin.firestore();
    await db.collection('users').doc(context.auth.uid).set({
        dpdpConsentAccepted: true,
        dpdpConsentVersion: data?.version || '1.0',
        dpdpConsentAt: admin.firestore.FieldValue.serverTimestamp()
    }, { merge: true });
    return { success: true };
});
/**
 * India DPDP Act: Download my data (returns all personal, profile, application, credential, and ledger records).
 */
exports.downloadMyData = functions
    .region('asia-south1')
    .https.onCall(async (_, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const uid = context.auth.uid;
    await enforceRateLimit(uid, 'dpdp_export', 5);
    const db = admin.firestore();
    const [userSnap, profSnap, credsSnap, appsSnap, ledgerSnap] = await Promise.all([
        db.collection('users').doc(uid).get(),
        db.collection('student_profiles').doc(uid).get(),
        db.collection('credentials').where('studentUid', '==', uid).get(),
        db.collection('applications').where('studentUid', '==', uid).get(),
        db.collection('ledger').where('studentUid', '==', uid).get()
    ]);
    await db.collection('audit_log').add({
        action: 'DPDP_DATA_DOWNLOAD',
        uid,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return {
        exportedAt: new Date().toISOString(),
        user: userSnap.data() || null,
        studentProfile: profSnap.data() || null,
        credentials: credsSnap.docs.map((d) => ({ id: d.id, ...d.data() })),
        applications: appsSnap.docs.map((d) => ({ id: d.id, ...d.data() })),
        ledger: ledgerSnap.docs.map((d) => ({ id: d.id, ...d.data() }))
    };
});
/**
 * India DPDP Act: Delete my account
 * - Anonymizes PII in users & student_profiles
 * - Keeps financial ledger entries required by Indian tax/accounting law
 * - Deletes Auth account
 */
exports.deleteMyAccount = functions
    .region('asia-south1')
    .https.onCall(async (_, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const uid = context.auth.uid;
    const db = admin.firestore();
    await db.collection('users').doc(uid).set({
        name: 'Deleted User',
        phone: admin.firestore.FieldValue.delete(),
        email: admin.firestore.FieldValue.delete(),
        dob: admin.firestore.FieldValue.delete(),
        deletedAt: admin.firestore.FieldValue.serverTimestamp(),
        accountStatus: 'ANONYMIZED'
    }, { merge: true });
    await db.collection('student_profiles').doc(uid).set({
        upiHandle: admin.firestore.FieldValue.delete(),
        upiMasked: admin.firestore.FieldValue.delete(),
        panLast4: admin.firestore.FieldValue.delete(),
        hideFromRecruiterSearch: true,
        deletedAt: admin.firestore.FieldValue.serverTimestamp()
    }, { merge: true });
    await db.collection('audit_log').add({
        action: 'DPDP_ACCOUNT_ANONYMIZED',
        uid,
        note: 'PII anonymized; statutory ledger entries retained',
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    try {
        await admin.auth().deleteUser(uid);
    }
    catch {
        // If emulator or already deleted
    }
    return { success: true, anonymized: true };
});
//# sourceMappingURL=privacy_engine.js.map