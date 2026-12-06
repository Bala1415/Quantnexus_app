"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.exportPipelineCsv = exports.respondInterviewRequest = exports.managePipeline = exports.searchVerifiedStudents = void 0;
const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");
/**
 * Verifies the recruiter has an active Talent Sourcing plan (set by super_admin).
 */
async function assertRecruiterPlan(uid, tokenStaffRole) {
    if (tokenStaffRole)
        return;
    const db = admin.firestore();
    const userSnap = await db.collection('users').doc(uid).get();
    const uData = userSnap.data() || {};
    if (uData.role !== 'recruiter' && uData.role !== 'admin') {
        throw new functions.https.HttpsError('permission-denied', 'Recruiter role required');
    }
    if (uData.talentSourcingPlanActive === true)
        return;
    if (uData.clientOrgId) {
        const orgSnap = await db.collection('client_orgs').doc(uData.clientOrgId).get();
        if (orgSnap.data()?.talentSourcingPlanActive === true)
            return;
    }
    throw new functions.https.HttpsError('failed-precondition', 'Active Talent Sourcing plan required on your organization. Contact QuantNexs super_admin.');
}
/**
 * 1. searchVerifiedStudents - Only paid, approved work counts; excludes opted-out students; no phone/email returned.
 */
exports.searchVerifiedStudents = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    await assertRecruiterPlan(context.auth.uid, context.auth.token.staffRole);
    const { track = 'All', minHours = 0, minRating = 0.0, gradYear = '', city = '' } = data || {};
    const db = admin.firestore();
    const profSnap = await db.collection('student_profiles').get();
    const credsSnap = await db
        .collection('credentials')
        .where('type', '==', 'SPRINT_BADGE')
        .where('status', '==', 'ACTIVE')
        .get();
    const badgesByStudent = {};
    for (const c of credsSnap.docs) {
        const d = c.data();
        const suid = d.studentUid;
        if (!suid)
            continue;
        if (!badgesByStudent[suid])
            badgesByStudent[suid] = [];
        badgesByStudent[suid].push({ id: c.id, ...d });
    }
    const results = [];
    for (const doc of profSnap.docs) {
        const p = doc.data();
        if (p.hideFromRecruiterSearch === true)
            continue; // Opted out
        const uid = doc.id;
        const badges = badgesByStudent[uid] || [];
        const verifiedHours = badges.reduce((s, b) => s + Number(b.effortHours || 0), 0);
        const projectCount = badges.length;
        const ratingAvg = Number(p.ratingAvg || 0);
        if (verifiedHours < Number(minHours))
            continue;
        if (ratingAvg < Number(minRating))
            continue;
        const userSnap = await db.collection('users').doc(uid).get();
        const u = userSnap.data() || {};
        if (gradYear && (u.gradYear || '').toString() !== gradYear.toString())
            continue;
        if (city && !(u.city || '').toString().toLowerCase().includes(city.toString().toLowerCase()))
            continue;
        const studentTrack = (p.track || 'Coding').toString();
        if (track && track !== 'All' && !studentTrack.toLowerCase().includes(track.toString().toLowerCase())) {
            continue;
        }
        results.push({
            uid,
            name: u.name || 'TaskPulse Fellow',
            college: u.collegeId || 'Partner College',
            department: p.department || u.department || 'Engineering',
            gradYear: u.gradYear || '2026',
            city: u.city || 'Chennai',
            track: studentTrack,
            skillScore: Number(p.skillScore || 75),
            verifiedHours,
            projectCount,
            ratingAvg,
            topSkills: badges.map((b) => b.category).filter(Boolean).slice(0, 3),
            badges: badges.map((b) => ({
                id: b.id,
                gigTitle: b.gigTitle,
                category: b.category,
                effortHours: b.effortHours,
                clientRating: b.clientRating,
                evidenceLinks: b.evidenceLinks || []
            }))
        });
    }
    return { students: results };
});
/**
 * 2 & 6. managePipeline - Shortlist, Interview requested, Offer made, or Mark hired (conversion fee).
 */
exports.managePipeline = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    await assertRecruiterPlan(context.auth.uid, context.auth.token.staffRole);
    const { studentUid, stage, note } = data;
    if (!studentUid || !['SHORTLISTED', 'INTERVIEW_REQUESTED', 'OFFER_MADE', 'HIRED'].includes(stage)) {
        throw new functions.https.HttpsError('invalid-argument', 'Valid studentUid and stage required');
    }
    const db = admin.firestore();
    const docId = `${context.auth.uid}_${studentUid}`;
    await db.collection('recruiter_pipeline').doc(docId).set({
        recruiterUid: context.auth.uid,
        studentUid,
        stage,
        note: note || '',
        updatedAt: admin.firestore.FieldValue.serverTimestamp()
    }, { merge: true });
    if (stage === 'INTERVIEW_REQUESTED') {
        await db.collection('interview_requests').add({
            recruiterUid: context.auth.uid,
            studentUid,
            note: note || 'Would like to invite you for an interview based on your verified TaskPulse work.',
            status: 'PENDING',
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    if (stage === 'HIRED') {
        await db.collection('conversion_fees').add({
            recruiterUid: context.auth.uid,
            studentUid,
            status: 'PENDING_FINANCE_CALC',
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    await db.collection('audit_log').add({
        action: `RECRUITER_PIPELINE_${stage}`,
        recruiterUid: context.auth.uid,
        studentUid,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, studentUid, stage };
});
/**
 * Student accepts or declines an in-app interview request.
 */
exports.respondInterviewRequest = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { requestId, accept } = data;
    if (!requestId) {
        throw new functions.https.HttpsError('invalid-argument', 'requestId is required');
    }
    const db = admin.firestore();
    const ref = db.collection('interview_requests').doc(requestId);
    const snap = await ref.get();
    if (!snap.exists || snap.data()?.studentUid !== context.auth.uid) {
        throw new functions.https.HttpsError('permission-denied', 'Not your interview request');
    }
    await ref.update({
        status: accept ? 'ACCEPTED' : 'DECLINED',
        respondedAt: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, status: accept ? 'ACCEPTED' : 'DECLINED' };
});
/**
 * 3. exportPipelineCsv - Exports Name, College, Track, Hours, Rating, Stage (NO phone or email).
 */
exports.exportPipelineCsv = functions
    .region('asia-south1')
    .https.onCall(async (_, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    await assertRecruiterPlan(context.auth.uid, context.auth.token.staffRole);
    const db = admin.firestore();
    const pipeSnap = await db.collection('recruiter_pipeline').where('recruiterUid', '==', context.auth.uid).get();
    const rows = ['Name,College,Track,VerifiedHours,Rating,Stage'];
    for (const pDoc of pipeSnap.docs) {
        const pData = pDoc.data();
        const suid = pData.studentUid;
        const userSnap = await db.collection('users').doc(suid).get();
        const profSnap = await db.collection('student_profiles').doc(suid).get();
        const name = (userSnap.data()?.name || 'Fellow').toString().replace(/,/g, ' ');
        const college = (userSnap.data()?.collegeId || 'College').toString().replace(/,/g, ' ');
        const track = (profSnap.data()?.track || 'General').toString().replace(/,/g, ' ');
        const rating = Number(profSnap.data()?.ratingAvg || 0);
        const credsSnap = await db.collection('credentials').where('studentUid', '==', suid).where('status', '==', 'ACTIVE').get();
        const hours = credsSnap.docs.reduce((s, d) => s + Number(d.data().effortHours || 0), 0);
        rows.push(`${name},${college},${track},${hours},${rating},${pData.stage}`);
    }
    const csv = rows.join('\n');
    await db.collection('mail_queue').add({
        toUid: context.auth.uid,
        subject: 'TaskPulse Recruiter Pipeline Export',
        attachmentCsv: csv,
        createdAt: admin.firestore.FieldValue.serverTimestamp()
    });
    await db.collection('audit_log').add({
        action: 'EXPORT_RECRUITER_PIPELINE_CSV',
        recruiterUid: context.auth.uid,
        rowCount: pipeSnap.size,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, csv };
});
//# sourceMappingURL=recruiter_engine.js.map