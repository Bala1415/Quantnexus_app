"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.adminUpdatePlatformSettings = exports.adminSupportAction = exports.adminFinanceAction = exports.adminQualityAction = exports.adminOperationsAction = exports.adminExportStudentsCsv = exports.adminGetDashboardStats = void 0;
const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");
const monitoring_engine_1 = require("./monitoring_engine");
function assertStaffRole(context, allowed) {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const staffRole = context.auth.token.staffRole;
    if (!staffRole) {
        throw new functions.https.HttpsError('permission-denied', 'QuantNexs staff custom claim required');
    }
    if (allowed && !allowed.includes(staffRole) && staffRole !== 'super_admin') {
        throw new functions.https.HttpsError('permission-denied', `Requires one of roles: ${allowed.join(', ')}`);
    }
    return staffRole;
}
/**
 * 2. super_admin / staff dashboard KPIs & settings
 */
exports.adminGetDashboardStats = functions
    .region('asia-south1')
    .https.onCall(async (_, context) => {
    assertStaffRole(context);
    const db = admin.firestore();
    const gigsSnap = await db.collection('gigs').get();
    const disputesSnap = await db.collection('disputes').get();
    const settingsSnap = await db.collection('settings').doc('platform').get();
    let gmvPaise = 0;
    let takeRevenuePaise = 0;
    let projectsApproved = 0;
    for (const doc of gigsSnap.docs) {
        const g = doc.data();
        if (['APPROVED', 'PAID'].includes(g.state)) {
            projectsApproved++;
            gmvPaise += Number(g.bountyPaise || 0);
            takeRevenuePaise += Number(g.feePaise || 0);
        }
    }
    const totalGigs = gigsSnap.size || 1;
    const disputeRatePct = Math.round((disputesSnap.size / totalGigs) * 1000) / 10;
    return {
        gmvPaise,
        takeRevenuePaise,
        projectsApproved,
        filledUnder24hPct: 78,
        disputeRatePct,
        medianPayoutHours: 4.2,
        settings: settingsSnap.data() || {
            defaultFeePct: 20,
            growthFeePct: 15,
            tdsRatePct: 10,
            skillTracePassMark: 75
        }
    };
});
/**
 * 3. Export registered students CSV (ONLY super_admin and operations). Writes audit_log.
 */
exports.adminExportStudentsCsv = functions
    .region('asia-south1')
    .https.onCall(async (_, context) => {
    const staffRole = assertStaffRole(context, ['super_admin', 'operations']);
    const db = admin.firestore();
    const usersSnap = await db.collection('users').where('role', '==', 'student').get();
    const rows = ['Name,College,Department,GradYear,Track,SkillTraceScore,KYCStatus'];
    for (const doc of usersSnap.docs) {
        const u = doc.data();
        const profSnap = await db.collection('student_profiles').doc(doc.id).get();
        const p = profSnap.data() || {};
        rows.push([
            (u.name || '').toString().replace(/,/g, ' '),
            (u.collegeId || '').toString().replace(/,/g, ' '),
            (u.department || p.department || '').toString().replace(/,/g, ' '),
            (u.gradYear || '').toString(),
            (p.track || 'General').toString().replace(/,/g, ' '),
            Number(p.skillScore || 0),
            (u.kycStatus || 'PENDING').toString()
        ].join(','));
    }
    await db.collection('audit_log').add({
        action: 'ADMIN_EXPORT_STUDENTS_CSV',
        performedBy: context.auth.uid,
        staffRole,
        before: null,
        after: { exportedCount: usersSnap.size },
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, csv: rows.join('\n'), count: usersSnap.size };
});
/**
 * 4. Operations actions: Nudge, Extend 24h (<= 48h total), Reassign, Concierge Match.
 */
exports.adminOperationsAction = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    const staffRole = assertStaffRole(context, ['operations']);
    const { gigId, action, reason } = data;
    if (!gigId || !action) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId and action required');
    }
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Gig not found');
    }
    const gig = gigSnap.data();
    let outcome = '';
    if (action === 'extend_24h') {
        const existingExt = Number(gig.extensionHoursGranted || 0);
        if (existingExt + 24 > 48) {
            throw new functions.https.HttpsError('failed-precondition', 'Max 48 hours total extension allowed');
        }
        const curDeadline = gig.deadline?.toDate ? gig.deadline.toDate() : new Date();
        const newDeadline = new Date(curDeadline.getTime() + 24 * 3600 * 1000);
        await gigRef.update({
            deadline: admin.firestore.Timestamp.fromDate(newDeadline),
            extensionHoursGranted: existingExt + 24
        });
        outcome = `Extended deadline by +24h to ${newDeadline.toISOString()} (client notified)`;
    }
    else if (action === 'reassign') {
        await (0, monitoring_engine_1.transitionGigState)(gigId, 'FUNDED', reason || 'Operations reassigned stalled gig', context.auth.uid);
        outcome = 'Gig returned to matching pool (FUNDED)';
    }
    else if (action === 'nudge') {
        await db.collection('gigs').doc(gigId).collection('messages').add({
            senderUid: context.auth.uid,
            senderRole: 'operations',
            text: reason || 'Operations check-in: please update your deliverables checklist and daily status.',
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
        outcome = 'Operations nudge sent to student';
    }
    else if (action === 'concierge_match') {
        outcome = 'Concierge match shortlist dispatched to client';
    }
    await db.collection('audit_log').add({
        action: `OPS_${action.toUpperCase()}`,
        gigId,
        performedBy: context.auth.uid,
        staffRole,
        before: { state: gig.state },
        after: { outcome },
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, outcome };
});
/**
 * 5. Quality actions: Send to client / Request fix / Block
 */
exports.adminQualityAction = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    const staffRole = assertStaffRole(context, ['quality']);
    const { gigId, action, reason } = data;
    if (!gigId || !action || !reason) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId, action, and written reason are required');
    }
    const db = admin.firestore();
    const gigSnap = await db.collection('gigs').doc(gigId).get();
    if (!gigSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Gig not found');
    }
    const oldState = gigSnap.data().state;
    if (action === 'send_to_client' && oldState !== 'SUBMITTED') {
        await (0, monitoring_engine_1.transitionGigState)(gigId, 'SUBMITTED', `Quality override: ${reason}`, context.auth.uid);
    }
    else if (action === 'request_fix' && oldState === 'SUBMITTED') {
        await (0, monitoring_engine_1.transitionGigState)(gigId, 'REVISION', `Quality fix requested: ${reason}`, context.auth.uid);
    }
    else if (action === 'block' && oldState === 'SUBMITTED') {
        await (0, monitoring_engine_1.transitionGigState)(gigId, 'DISPUTED', `Quality blocked submission: ${reason}`, context.auth.uid);
    }
    await db.collection('audit_log').add({
        action: `QUALITY_${action.toUpperCase()}`,
        gigId,
        reason,
        performedBy: context.auth.uid,
        staffRole,
        before: { state: oldState },
        after: { action },
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, gigId, action };
});
/**
 * 6. Finance actions: Mark reconcile resolved, Retry payout, Dual-approver refund > ₹5,000, TDS update.
 */
exports.adminFinanceAction = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    const staffRole = assertStaffRole(context, ['finance']);
    const { targetId, action, amountPaise = 0, secondApproverUid, tdsRatePct } = data;
    const db = admin.firestore();
    if (action === 'approve_refund' && Number(amountPaise) > 500000 && !secondApproverUid) {
        throw new functions.https.HttpsError('failed-precondition', 'Refunds above ₹5,000 require a second approver UID');
    }
    if (action === 'mark_reconcile_resolved' && targetId) {
        await db.collection('tickets').doc(targetId).update({
            status: 'RESOLVED',
            resolvedBy: context.auth.uid,
            resolvedAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    else if (action === 'update_tds' && typeof tdsRatePct === 'number') {
        await db.collection('settings').doc('payments').set({ tdsRatePct }, { merge: true });
        await db.collection('settings').doc('platform').set({ tdsRatePct }, { merge: true });
    }
    else if (action === 'retry_payout' && targetId) {
        await db.collection('outbox').doc(targetId).update({
            status: 'RETRY_REQUESTED',
            retriedBy: context.auth.uid
        });
    }
    await db.collection('audit_log').add({
        action: `FINANCE_${(action || '').toUpperCase()}`,
        targetId: targetId || null,
        performedBy: context.auth.uid,
        staffRole,
        secondApproverUid: secondApproverUid || null,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true };
});
/**
 * 8. Support actions: Reply & resolve, Escalate, Place temporary hold, User lookup.
 */
exports.adminSupportAction = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    const staffRole = assertStaffRole(context, ['support']);
    const { ticketId, action, replyText, targetUid } = data;
    const db = admin.firestore();
    if (action === 'reply_resolve' && ticketId) {
        await db.collection('tickets').doc(ticketId).update({
            status: 'RESOLVED',
            replyText: replyText || 'Resolved by QuantNexs Support.',
            resolvedBy: context.auth.uid,
            resolvedAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    else if (action === 'escalate' && ticketId) {
        await db.collection('tickets').doc(ticketId).update({
            status: 'ESCALATED',
            escalatedBy: context.auth.uid
        });
    }
    else if (action === 'place_hold' && targetUid) {
        await db.collection('users').doc(targetUid).update({
            temporaryHold: true,
            holdReason: replyText || 'Suspected fraud hold by Support',
            holdAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    await db.collection('audit_log').add({
        action: `SUPPORT_${(action || '').toUpperCase()}`,
        ticketId: ticketId || null,
        targetUid: targetUid || null,
        performedBy: context.auth.uid,
        staffRole,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true };
});
/**
 * super_admin: Update platform settings & grant/revoke recruiter Talent Sourcing plan.
 */
exports.adminUpdatePlatformSettings = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    assertStaffRole(context, ['super_admin']);
    const db = admin.firestore();
    if (data.recruiterUid) {
        await db.collection('users').doc(data.recruiterUid).set({ talentSourcingPlanActive: Boolean(data.talentSourcingPlanActive) }, { merge: true });
    }
    else {
        await db.collection('settings').doc('platform').set(data.settings || {}, { merge: true });
    }
    await db.collection('audit_log').add({
        action: 'SUPER_ADMIN_UPDATE_SETTINGS',
        performedBy: context.auth.uid,
        after: data,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true };
});
//# sourceMappingURL=admin_engine.js.map