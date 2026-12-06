"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.verifyCredential = exports.verifyCredentialCall = exports.revokeCredential = exports.approveCertificate = exports.checkCertificateEligibility = exports.onGigPaidIssueBadge = void 0;
exports.signPayloadEd25519 = signPayloadEd25519;
exports.verifyPayloadEd25519 = verifyPayloadEd25519;
const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");
const crypto = require("crypto");
// Ephemeral/configured Ed25519 signing keypair (in production, fetched from Google Cloud KMS / Secret Manager)
let cachedKeyPair = null;
function getSigningKeys() {
    if (process.env.ED25519_PRIVATE_KEY && process.env.ED25519_PUBLIC_KEY) {
        return {
            privateKey: process.env.ED25519_PRIVATE_KEY.replace(/\\n/g, '\n'),
            publicKey: process.env.ED25519_PUBLIC_KEY.replace(/\\n/g, '\n')
        };
    }
    if (!cachedKeyPair) {
        const { publicKey, privateKey } = crypto.generateKeyPairSync('ed25519', {
            publicKeyEncoding: { type: 'spki', format: 'pem' },
            privateKeyEncoding: { type: 'pkcs8', format: 'pem' }
        });
        cachedKeyPair = { privateKey, publicKey };
    }
    return cachedKeyPair;
}
function signPayloadEd25519(payload) {
    const canonicalPayload = JSON.stringify(payload, Object.keys(payload).sort());
    const keys = getSigningKeys();
    const sig = crypto.sign(null, Buffer.from(canonicalPayload, 'utf8'), keys.privateKey);
    return {
        signature: sig.toString('base64'),
        publicKey: keys.publicKey,
        canonicalPayload
    };
}
function verifyPayloadEd25519(canonicalPayload, signatureB64, publicKeyPem) {
    try {
        return crypto.verify(null, Buffer.from(canonicalPayload, 'utf8'), publicKeyPem, Buffer.from(signatureB64, 'base64'));
    }
    catch {
        return false;
    }
}
function formatCredentialId(prefix) {
    const year = new Date().getFullYear();
    const seq = String(Math.floor(100000 + Math.random() * 900000));
    return `QN-${prefix}-${year}-${seq}`;
}
/**
 * 1. On gig PAID -> Issue signed Sprint Badge in credentials/{id}
 */
exports.onGigPaidIssueBadge = functions
    .region('asia-south1')
    .firestore.document('gigs/{gigId}')
    .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const gigId = context.params.gigId;
    if (before.state === after.state || after.state !== 'PAID')
        return null;
    if (!after.studentUid)
        return null;
    const db = admin.firestore();
    const existingSnap = await db
        .collection('credentials')
        .where('gigId', '==', gigId)
        .where('type', '==', 'SPRINT_BADGE')
        .limit(1)
        .get();
    if (!existingSnap.empty)
        return null;
    const studentUid = after.studentUid;
    const userSnap = await db.collection('users').doc(studentUid).get();
    const profSnap = await db.collection('student_profiles').doc(studentUid).get();
    const reviewSnap = await db.collection('reviews').doc(gigId).get();
    const subSnap = after.latestSubmissionId
        ? await db.collection('submissions').doc(after.latestSubmissionId).get()
        : null;
    const studentName = userSnap.data()?.name || 'TaskPulse Fellow';
    const hideClientNames = profSnap.data()?.hideClientNames === true;
    const clientName = hideClientNames ? 'Confidential client' : (after.clientOrgName || 'QuantNexs Partner Client');
    const clientRating = Number(reviewSnap.data()?.rating || 5);
    const gateScore = Number(subSnap?.data()?.gateScore || 85);
    const evidenceLinks = Array.isArray(subSnap?.data()?.evidence)
        ? subSnap.data().evidence.map((e) => e.url).filter(Boolean)
        : [];
    const credentialId = formatCredentialId('BDG');
    const issuedAt = new Date().toISOString();
    const payload = {
        id: credentialId,
        type: 'SPRINT_BADGE',
        studentUid,
        studentName,
        gigId,
        gigTitle: after.title || 'Micro-Internship Sprint',
        category: after.track || 'General',
        effortHours: Number(after.certificateHours || after.effortHours || 10),
        clientRating,
        clientName,
        gateScore,
        issuedAt
    };
    const signed = signPayloadEd25519(payload);
    await db.collection('credentials').doc(credentialId).set({
        ...payload,
        evidenceLinks,
        status: 'ACTIVE',
        signature: signed.signature,
        publicKey: signed.publicKey,
        canonicalPayload: signed.canonicalPayload,
        verifyUrl: `https://taskpulse-dev-5db73.web.app/verify/${credentialId}`,
        createdAt: admin.firestore.FieldValue.serverTimestamp()
    });
    await db.collection('audit_log').add({
        action: 'ISSUE_SPRINT_BADGE',
        credentialId,
        gigId,
        studentUid,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return null;
});
/**
 * 2. Nightly Eligibility Check -> Adds students with >= 40h and >= 4 badges (0 open disputes) to approval queue.
 */
exports.checkCertificateEligibility = functions
    .region('asia-south1')
    .pubsub.schedule('every 24 hours')
    .timeZone('Asia/Kolkata')
    .onRun(async () => {
    const db = admin.firestore();
    const badgesSnap = await db
        .collection('credentials')
        .where('type', '==', 'SPRINT_BADGE')
        .where('status', '==', 'ACTIVE')
        .get();
    const byStudent = {};
    for (const doc of badgesSnap.docs) {
        const d = doc.data();
        const uid = d.studentUid;
        if (!uid)
            continue;
        if (!byStudent[uid])
            byStudent[uid] = { hours: 0, count: 0 };
        byStudent[uid].hours += Number(d.effortHours || 0);
        byStudent[uid].count += 1;
    }
    for (const [uid, stats] of Object.entries(byStudent)) {
        if (stats.hours >= 40 && stats.count >= 4) {
            const openDisputes = await db
                .collection('disputes')
                .where('studentUid', '==', uid)
                .where('status', '==', 'OPEN')
                .limit(1)
                .get();
            if (openDisputes.empty) {
                await db.collection('certificate_queue').doc(uid).set({
                    studentUid: uid,
                    verifiedHours: stats.hours,
                    projectCount: stats.count,
                    status: 'PENDING_STAFF_APPROVAL',
                    updatedAt: admin.firestore.FieldValue.serverTimestamp()
                }, { merge: true });
            }
        }
    }
    return null;
});
/**
 * 3. approveCertificate(uid) - Callable ONLY by certificates or super_admin staff.
 */
exports.approveCertificate = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const staffRole = context.auth.token.staffRole;
    if (staffRole !== 'certificates' && staffRole !== 'super_admin') {
        throw new functions.https.HttpsError('permission-denied', 'Only certificates staff can approve certificates');
    }
    const { uid } = data;
    if (!uid) {
        throw new functions.https.HttpsError('invalid-argument', 'Target student uid is required');
    }
    const db = admin.firestore();
    const badgesSnap = await db
        .collection('credentials')
        .where('studentUid', '==', uid)
        .where('type', '==', 'SPRINT_BADGE')
        .where('status', '==', 'ACTIVE')
        .get();
    let totalHours = 0;
    const skills = new Set();
    const clients = new Set();
    for (const b of badgesSnap.docs) {
        const d = b.data();
        totalHours += Number(d.effortHours || 0);
        if (d.category)
            skills.add(d.category);
        if (d.clientName)
            clients.add(d.clientName);
    }
    if (totalHours < 40 || badgesSnap.size < 4) {
        throw new functions.https.HttpsError('failed-precondition', `Student has ${totalHours}/40 hours and ${badgesSnap.size}/4 projects. Rules not met.`);
    }
    const openDisputes = await db
        .collection('disputes')
        .where('studentUid', '==', uid)
        .where('status', '==', 'OPEN')
        .limit(1)
        .get();
    if (!openDisputes.empty) {
        throw new functions.https.HttpsError('failed-precondition', 'Student has open disputes');
    }
    const userSnap = await db.collection('users').doc(uid).get();
    const profSnap = await db.collection('student_profiles').doc(uid).get();
    const credentialId = formatCredentialId('MIC');
    const issuedAt = new Date().toISOString();
    const payload = {
        id: credentialId,
        type: 'MICRO_INTERNSHIP_CERTIFICATE',
        studentUid: uid,
        studentName: userSnap.data()?.name || 'TaskPulse Fellow',
        skillTraceScore: Number(profSnap.data()?.skillScore || 80),
        totalHours,
        projectCount: badgesSnap.size,
        skills: Array.from(skills),
        clients: Array.from(clients),
        issuedAt
    };
    const signed = signPayloadEd25519(payload);
    await db.collection('credentials').doc(credentialId).set({
        ...payload,
        status: 'ACTIVE',
        approvedBy: context.auth.uid,
        signature: signed.signature,
        publicKey: signed.publicKey,
        canonicalPayload: signed.canonicalPayload,
        verifyUrl: `https://taskpulse-dev-5db73.web.app/verify/${credentialId}`,
        createdAt: admin.firestore.FieldValue.serverTimestamp()
    });
    await db.collection('certificate_queue').doc(uid).set({ status: 'ISSUED', credentialId, approvedBy: context.auth.uid, approvedAt: admin.firestore.FieldValue.serverTimestamp() }, { merge: true });
    await db.collection('audit_log').add({
        action: 'APPROVE_MICRO_INTERNSHIP_CERTIFICATE',
        credentialId,
        studentUid: uid,
        approvedBy: context.auth.uid,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, credentialId, verifyUrl: `https://taskpulse-dev-5db73.web.app/verify/${credentialId}` };
});
/**
 * 4. revokeCredential(id, reason) - Callable ONLY by certificates or super_admin staff.
 */
exports.revokeCredential = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const staffRole = context.auth.token.staffRole;
    if (staffRole !== 'certificates' && staffRole !== 'super_admin') {
        throw new functions.https.HttpsError('permission-denied', 'Only certificates staff can revoke credentials');
    }
    const { id, reason } = data;
    if (!id || !reason) {
        throw new functions.https.HttpsError('invalid-argument', 'Credential id and reason are required');
    }
    const db = admin.firestore();
    const credRef = db.collection('credentials').doc(id);
    const credSnap = await credRef.get();
    if (!credSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Credential not found');
    }
    await credRef.update({
        status: 'REVOKED',
        revokedReason: reason,
        revokedBy: context.auth.uid,
        revokedAt: admin.firestore.FieldValue.serverTimestamp()
    });
    await db.collection('audit_log').add({
        action: 'REVOKE_CREDENTIAL',
        credentialId: id,
        reason,
        performedBy: context.auth.uid,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, id, status: 'REVOKED' };
});
async function performCredentialVerification(id) {
    const db = admin.firestore();
    const credSnap = await db.collection('credentials').doc(id).get();
    if (!credSnap.exists) {
        await db.collection('verification_logs').add({
            credentialId: id,
            result: 'NOT_FOUND',
            timestamp: admin.firestore.FieldValue.serverTimestamp()
        });
        return { found: false, status: 'NOT_FOUND', signatureValid: false };
    }
    const d = credSnap.data();
    const signatureValid = d.canonicalPayload && d.signature && d.publicKey
        ? verifyPayloadEd25519(d.canonicalPayload, d.signature, d.publicKey)
        : false;
    const status = d.status === 'REVOKED' ? 'REVOKED' : signatureValid ? 'VALID' : 'INVALID_SIGNATURE';
    await db.collection('verification_logs').add({
        credentialId: id,
        result: status,
        signatureValid,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return {
        found: true,
        id,
        status,
        signatureValid,
        holderName: d.studentName,
        type: d.type,
        issuedAt: d.issuedAt,
        revokedReason: d.revokedReason || null,
        keyFacts: {
            gigTitle: d.gigTitle || null,
            category: d.category || null,
            effortHours: d.effortHours || d.totalHours || 0,
            projectCount: d.projectCount || 1,
            clientName: d.clientName || null,
            clientRating: d.clientRating || null,
            gateScore: d.gateScore || null,
            skills: d.skills || []
        }
    };
}
/**
 * 5a. verifyCredentialCall (Flutter app callable)
 */
exports.verifyCredentialCall = functions
    .region('asia-south1')
    .https.onCall(async (data) => {
    const id = (data?.id || '').toString().trim();
    if (!id) {
        throw new functions.https.HttpsError('invalid-argument', 'Credential ID is required');
    }
    return await performCredentialVerification(id);
});
/**
 * 5b & 6. verifyCredential public HTTPS endpoint (JSON or public HTML page at /verify/<id>)
 */
exports.verifyCredential = functions
    .region('asia-south1')
    .https.onRequest(async (req, res) => {
    const pathParts = req.path.split('/').filter(Boolean);
    const id = req.query.id || (pathParts.length > 0 ? pathParts[pathParts.length - 1] : '');
    if (!id || id === 'verify') {
        res.status(400).json({ error: 'Credential ID required' });
        return;
    }
    const result = await performCredentialVerification(id);
    if (req.headers.accept?.includes('text/html') && !req.query.format) {
        const badgeColor = result.status === 'VALID' ? '#2E7D32' : '#A3360D';
        res.status(200).send(`<!doctype html>
<html><head><meta charset="utf-8"><title>TaskPulse Credential Verification</title>
<style>body{font-family:Inter,system-ui,sans-serif;background:#F5F8FA;margin:0;padding:32px;}
.card{max-width:560px;margin:0 auto;background:#fff;border:2px solid ${badgeColor};border-radius:16px;padding:28px;}
.pill{display:inline-block;padding:6px 14px;border-radius:20px;font-weight:700;color:#fff;background:${badgeColor};}
</style></head>
<body><div class="card">
<h2 style="color:#0E2F5A;margin-top:0">QuantNexs TaskPulse Verification</h2>
<p><span class="pill">${result.status}</span></p>
<p><strong>Credential ID:</strong> ${id}</p>
${result.found ? `<p><strong>Holder:</strong> ${result.holderName}</p><p><strong>Type:</strong> ${result.type}</p><p><strong>Issued:</strong> ${result.issuedAt}</p><p><strong>Ed25519 Signature Valid:</strong> ${result.signatureValid}</p>` : '<p>No matching credential found.</p>'}
</div></body></html>`);
        return;
    }
    res.status(200).json(result);
});
//# sourceMappingURL=certificate_engine.js.map