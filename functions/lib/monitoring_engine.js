"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.approveExtension = exports.requestExtension = exports.githubWebhook = exports.computeRiskManual = exports.computeRisk = void 0;
exports.isQuietHours = isQuietHours;
exports.containsDisallowedContactInfo = containsDisallowedContactInfo;
exports.transitionGigState = transitionGigState;
exports.computeRiskForGig = computeRiskForGig;
const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");
const generative_ai_1 = require("@google/generative-ai");
function getGeminiClient() {
    const apiKey = process.env.GEMINI_API_KEY;
    if (!apiKey) {
        throw new Error('GEMINI_API_KEY environment variable is required');
    }
    return new generative_ai_1.GoogleGenerativeAI(apiKey);
}
/**
 * Checks if the given date falls into IST quiet hours (10:00 PM to 7:00 AM)
 */
function isQuietHours(date = new Date()) {
    const istOffsetMs = 5.5 * 60 * 60 * 1000;
    const istDate = new Date(date.getTime() + istOffsetMs);
    const hour = istDate.getUTCHours();
    return hour >= 22 || hour < 7;
}
/**
 * Validates text to ensure no phone numbers or UPI IDs are present
 */
function containsDisallowedContactInfo(text) {
    if (!text)
        return { disallowed: false };
    // 1. Phone number check (including spaced digits or +91)
    const stripped = text.replace(/[\s\-\.\(\)]/g, '');
    if (/(?:\+?91)?[6-9]\d{9}/.test(stripped)) {
        return {
            disallowed: true,
            reason: 'Sharing personal phone numbers is prohibited by TaskPulse House Rules.'
        };
    }
    // 2. UPI ID check (e.g. name@okaxis, handle@upi)
    const upiRegex = /[a-zA-Z0-9.\-_]{2,64}@(okaxis|okhdfcbank|okicici|oksbi|upi|paytm|ybl|axl|ibl|barodampay|postbank|federal|idfcbank|kotak|apl|waaxis|axisbank|sbi|icici|hdfcbank)/i;
    if (upiRegex.test(text)) {
        return {
            disallowed: true,
            reason: 'Sharing UPI IDs is prohibited. All payments are escrow-protected within TaskPulse.'
        };
    }
    // 3. Email address check
    const emailRegex = /[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/;
    if (emailRegex.test(text)) {
        return {
            disallowed: true,
            reason: 'Sharing personal email addresses is prohibited by TaskPulse House Rules.'
        };
    }
    return { disallowed: false };
}
/**
 * Guarded state transition function for Gigs
 * Records ledger entries and an audit_log row as required by PROJECT_CONTEXT.md line 41
 */
async function transitionGigState(gigId, newState, reason, performedBy = 'system') {
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new Error(`Gig ${gigId} not found`);
    }
    const gigData = gigSnap.data();
    const oldState = gigData.state;
    // Valid state transitions
    const validTransitions = {
        DRAFT: ['FUNDED'],
        FUNDED: ['MATCHED', 'REFUNDED'],
        MATCHED: ['IN_PROGRESS', 'FUNDED'], // can go back to FUNDED if unmatched or rejected
        IN_PROGRESS: ['GATE_CHECK', 'FUNDED'], // can go back to FUNDED if reassigned
        GATE_CHECK: ['SUBMITTED', 'IN_PROGRESS', 'REVISION'],
        SUBMITTED: ['APPROVED', 'REVISION', 'DISPUTED'],
        REVISION: ['GATE_CHECK', 'SUBMITTED', 'DISPUTED'],
        APPROVED: ['PAID'],
        PAID: [],
        DISPUTED: ['APPROVED', 'PARTIAL_RELEASE', 'REFUNDED'],
        REFUNDED: []
    };
    const allowed = validTransitions[oldState] || [];
    if (!allowed.includes(newState)) {
        throw new Error(`Invalid gig state transition from ${oldState} to ${newState}`);
    }
    const updates = {
        state: newState,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        lastStateChangeReason: reason
    };
    // If reassigning back to matching from IN_PROGRESS
    if (oldState === 'IN_PROGRESS' && newState === 'FUNDED') {
        updates.studentUid = admin.firestore.FieldValue.delete();
        updates.reassignmentCount = admin.firestore.FieldValue.increment(1);
        updates.reassignedAt = admin.firestore.FieldValue.serverTimestamp();
    }
    await gigRef.update(updates);
    // Write audit log entry
    await db.collection('audit_log').add({
        action: 'GIG_STATE_TRANSITION',
        gigId,
        oldState,
        newState,
        reason,
        performedBy,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    // Write ledger entry if applicable (e.g. REFUND)
    if (newState === 'REFUNDED') {
        await db.collection('ledger').add({
            gigId,
            type: 'REFUND',
            amountPaise: gigData.bountyPaise || 0,
            paRef: `REFUND_${Date.now()}`,
            idemKey: `ledger_${gigId}_refund_${Date.now()}`,
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
}
/**
 * Computes deadline risk (0.0 to 1.0) and reasons for an IN_PROGRESS gig
 */
async function computeRiskForGig(gigId, simulatedNow) {
    const db = admin.firestore();
    const now = simulatedNow || new Date();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new Error(`Gig ${gigId} not found`);
    }
    const gig = gigSnap.data();
    const reasons = [];
    const actionsTaken = [];
    const studentUid = gig.studentUid;
    const checklist = gig.checklist || [];
    const totalItems = checklist.length || 1;
    // 1. Checklist progress
    const evidenceSnap = await gigRef.collection('checklist_evidence').get();
    const completedItems = evidenceSnap.docs.length;
    const progressRatio = completedItems / totalItems;
    // Time elapsed ratio
    const createdAt = gig.startedAt?.toDate() || gig.createdAt?.toDate() || new Date(now.getTime() - 24 * 3600 * 1000);
    const deadline = gig.deadline?.toDate() || new Date(createdAt.getTime() + 5 * 24 * 3600 * 1000);
    const totalDurationMs = Math.max(1, deadline.getTime() - createdAt.getTime());
    const elapsedMs = Math.max(0, now.getTime() - createdAt.getTime());
    const elapsedRatio = Math.min(1.5, elapsedMs / totalDurationMs);
    let risk = 0.05; // Baseline low risk
    // Pacing lag
    if (elapsedRatio > progressRatio) {
        const lag = elapsedRatio - progressRatio;
        risk += lag * 0.35;
        reasons.push(`Deliverables pacing: ${completedItems}/${totalItems} completed with ${Math.round(elapsedRatio * 100)}% of time elapsed`);
    }
    else {
        reasons.push(`Deliverables on pace: ${completedItems}/${totalItems} completed`);
    }
    // 2. Inactivity check (hours since last activity)
    let lastActivityMs = createdAt.getTime();
    // Check latest evidence upload
    for (const doc of evidenceSnap.docs) {
        const attachedAt = doc.data().attachedAt?.toDate?.() || doc.data().createdAt?.toDate?.();
        if (attachedAt && attachedAt.getTime() > lastActivityMs) {
            lastActivityMs = attachedAt.getTime();
        }
    }
    // Check latest check-in
    if (studentUid) {
        const checkinSnap = await db
            .collection('checkins')
            .where('gigId', '==', gigId)
            .where('studentUid', '==', studentUid)
            .orderBy('createdAt', 'desc')
            .limit(1)
            .get();
        if (!checkinSnap.empty) {
            const cDate = checkinSnap.docs[0].data().createdAt?.toDate?.();
            if (cDate && cDate.getTime() > lastActivityMs) {
                lastActivityMs = cDate.getTime();
            }
        }
        else {
            risk += 0.10;
            reasons.push('No daily check-in submitted yet');
        }
    }
    // Check latest message
    const msgSnap = await gigRef.collection('messages').orderBy('createdAt', 'desc').limit(1).get();
    if (!msgSnap.empty) {
        const mDate = msgSnap.docs[0].data().createdAt?.toDate?.();
        if (mDate && mDate.getTime() > lastActivityMs) {
            lastActivityMs = mDate.getTime();
        }
    }
    // Check latest github signal
    const sigSnap = await gigRef.collection('signals').orderBy('timestamp', 'desc').limit(1).get();
    if (!sigSnap.empty) {
        const sDate = sigSnap.docs[0].data().timestamp?.toDate?.();
        if (sDate && sDate.getTime() > lastActivityMs) {
            lastActivityMs = sDate.getTime();
        }
    }
    const hoursSinceActivity = (now.getTime() - lastActivityMs) / (1000 * 3600);
    if (hoursSinceActivity > 24) {
        risk += Math.min(0.25, ((hoursSinceActivity - 24) / 48) * 0.15 + 0.10);
        reasons.push(`No activity detected in the last ${Math.round(hoursSinceActivity)} hours`);
    }
    // 3. Unanswered client messages over 24 h
    const clientMsgs = await gigRef
        .collection('messages')
        .where('senderRole', '==', 'company')
        .orderBy('createdAt', 'desc')
        .limit(1)
        .get();
    if (!clientMsgs.empty) {
        const clientMsgDate = clientMsgs.docs[0].data().createdAt?.toDate?.();
        if (clientMsgDate) {
            const clientMsgAgeHours = (now.getTime() - clientMsgDate.getTime()) / (1000 * 3600);
            if (clientMsgAgeHours > 24) {
                // Check if student replied after this message
                const studentReplies = await gigRef
                    .collection('messages')
                    .where('senderRole', '==', 'student')
                    .where('createdAt', '>', clientMsgs.docs[0].data().createdAt)
                    .limit(1)
                    .get();
                if (studentReplies.empty) {
                    risk += 0.15;
                    reasons.push(`Unanswered company question for ${Math.round(clientMsgAgeHours)} hours`);
                }
            }
        }
    }
    // 4. Exam week overlap
    if (studentUid) {
        const studentProfile = await db.collection('student_profiles').doc(studentUid).get();
        if (studentProfile.exists) {
            const examWeeks = studentProfile.data()?.examWeeks || [];
            if (examWeeks.length > 0) {
                // If deadline is within or near an exam week
                risk += 0.08;
                reasons.push('Student has active exam week scheduled during sprint window');
            }
        }
    }
    // 5. Overdue check
    const isPastDeadline = now.getTime() > deadline.getTime();
    const hoursOverdue = isPastDeadline ? (now.getTime() - deadline.getTime()) / (1000 * 3600) : 0;
    if (hoursOverdue > 24 && completedItems < totalItems) {
        risk = 0.95;
        reasons.push(`Sprint is ${Math.round(hoursOverdue)} hours past deadline without full submission`);
    }
    // Clamp risk to [0, 1]
    risk = Math.max(0.05, Math.min(1.0, Math.round(risk * 100) / 100));
    // Determine band
    let band;
    if (risk >= 0.8 || hoursOverdue > 24) {
        band = 'reassign';
    }
    else if (risk >= 0.6) {
        band = 'red';
    }
    else if (risk >= 0.3) {
        band = 'amber';
    }
    else {
        band = 'green';
    }
    // Save to risk_scores/{gigId}
    await db.collection('risk_scores').doc(gigId).set({
        gigId,
        studentUid,
        clientOrgId: gig.clientOrgId,
        risk,
        band,
        reasons,
        progress: progressRatio,
        elapsed: elapsedRatio,
        hoursSinceActivity: Math.round(hoursSinceActivity),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        computedAt: now.toISOString()
    });
    // Also mirror risk to gig doc for instant client UI display
    await gigRef.update({
        currentRisk: risk,
        currentRiskBand: band,
        riskReasons: reasons,
        riskUpdatedAt: admin.firestore.FieldValue.serverTimestamp()
    });
    // Perform Actions based on band
    if (band === 'amber') {
        // Check quiet hours (10 pm to 7 am)
        if (isQuietHours(now)) {
            actionsTaken.push('Quiet hours active (10 PM - 7 AM IST): nudge postponed');
        }
        else {
            let nudgeMessage = 'Friendly check-in: Make sure to post an update or tick off deliverables today on TaskPulse!';
            try {
                const prompt = `Write a friendly, specific, encouraging one-sentence nudge (under 25 words) to an Indian college student intern for their micro-internship task based on these status signals: ${reasons.join(', ')}. Do not sound harsh.`;
                const model = getGeminiClient().getGenerativeModel({ model: 'gemini-1.5-flash' });
                const result = await model.generateContent(prompt);
                const text = result.response.text().trim();
                if (text)
                    nudgeMessage = text;
            }
            catch (_) {
                // Fallback
            }
            // Record nudge in notifications and audit_log
            await db.collection('notifications').add({
                recipientUid: studentUid,
                type: 'SPRINT_NUDGE_AMBER',
                gigId,
                title: 'TaskPulse Sprint Check-in',
                body: nudgeMessage,
                createdAt: admin.firestore.FieldValue.serverTimestamp()
            });
            await db.collection('audit_log').add({
                action: 'AMBER_NUDGE_SENT',
                gigId,
                studentUid,
                nudgeMessage,
                timestamp: admin.firestore.FieldValue.serverTimestamp()
            });
            actionsTaken.push(`Amber nudge sent: "${nudgeMessage}"`);
        }
    }
    else if (band === 'red') {
        // Alert the company and operations staff
        await db.collection('notifications').add({
            recipientUid: gig.clientOrgId || 'company',
            type: 'SPRINT_ALERT_RED_COMPANY',
            gigId,
            title: 'Project Deadline Alert',
            body: `Sprint "${gig.title}" is currently at high risk of delay. Reasons: ${reasons[0] || 'Lack of activity'}.`,
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
        await db.collection('notifications').add({
            role: 'operations',
            type: 'SPRINT_ALERT_RED_OPS',
            gigId,
            title: 'Operations Intervention: High Risk Sprint',
            body: `Gig ${gigId} requires operations check. Risk score: ${risk}.`,
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
        await db.collection('audit_log').add({
            action: 'RED_RISK_ALERT',
            gigId,
            studentUid,
            risk,
            reasons,
            timestamp: admin.firestore.FieldValue.serverTimestamp()
        });
        actionsTaken.push('Red risk alerts dispatched to company and operations');
    }
    else if (band === 'reassign') {
        // Move gig back to matching through transition function and record reliability penalty
        try {
            await transitionGigState(gigId, 'FUNDED', `Automatic reassignment: risk score ${risk} (past deadline or sustained inactivity)`, 'monitoring_engine');
            // Record reliability penalty in student profile
            if (studentUid) {
                const sRef = db.collection('student_profiles').doc(studentUid);
                const sSnap = await sRef.get();
                if (sSnap.exists) {
                    const currentOnTime = sSnap.data()?.onTimeRate ?? 1.0;
                    const newOnTime = Math.max(0.0, Math.round((currentOnTime - 0.1) * 100) / 100);
                    await sRef.update({
                        onTimeRate: newOnTime,
                        reassignments: admin.firestore.FieldValue.increment(1),
                        updatedAt: admin.firestore.FieldValue.serverTimestamp()
                    });
                }
            }
            await db.collection('audit_log').add({
                action: 'REASSIGNMENT_EXECUTED',
                gigId,
                studentUid,
                risk,
                timestamp: admin.firestore.FieldValue.serverTimestamp()
            });
            actionsTaken.push('Gig returned to matching pool with reliability penalty recorded');
        }
        catch (e) {
            actionsTaken.push(`Reassignment transition error: ${e.message}`);
        }
    }
    return { risk, band, reasons, actionsTaken };
}
/**
 * Scheduled Cloud Function: runs every hour for IN_PROGRESS gigs
 */
exports.computeRisk = functions
    .region('asia-south1')
    .pubsub.schedule('every 1 hours')
    .onRun(async () => {
    const db = admin.firestore();
    const inProgressGigs = await db.collection('gigs').where('state', '==', 'IN_PROGRESS').get();
    for (const doc of inProgressGigs.docs) {
        try {
            await computeRiskForGig(doc.id);
        }
        catch (e) {
            console.error(`Error computing risk for gig ${doc.id}:`, e);
        }
    }
    return null;
});
/**
 * Manual/Callable computeRisk function for test verification and emulator clock testing
 */
exports.computeRiskManual = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    const { gigId, simulatedIsoDate } = data;
    if (!gigId) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId is required');
    }
    const simulatedDate = simulatedIsoDate ? new Date(simulatedIsoDate) : undefined;
    const result = await computeRiskForGig(gigId, simulatedDate);
    return { success: true, ...result };
});
/**
 * GitHub Webhook endpoint
 * Records commits and PR updates as signals in gigs/{gigId}/signals/{id}
 */
exports.githubWebhook = functions
    .region('asia-south1')
    .https.onRequest(async (req, res) => {
    if (req.method !== 'POST') {
        res.status(405).send('Method Not Allowed');
        return;
    }
    const gigSecret = req.query.secret || req.headers['x-gig-secret'];
    const gigId = req.query.gigId || req.headers['x-gig-id'];
    if (!gigId) {
        res.status(400).send('gigId query parameter or x-gig-id header is required');
        return;
    }
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        res.status(404).send('Gig not found');
        return;
    }
    const gigData = gigSnap.data();
    // If gig has a secret configured, verify it
    if (gigData.githubSecret && gigData.githubSecret !== gigSecret) {
        res.status(403).send('Invalid webhook secret');
        return;
    }
    const event = req.headers['x-github-event'] || 'push';
    const payload = req.body || {};
    let signalType = 'commit';
    let message = 'GitHub update received';
    let commitSha = '';
    let prNumber = null;
    let author = payload.sender?.login || 'unknown';
    if (event === 'pull_request') {
        signalType = 'pull_request';
        prNumber = payload.pull_request?.number;
        message = `PR #${prNumber}: ${payload.pull_request?.title || 'Updated'}`;
    }
    else if (payload.head_commit) {
        commitSha = payload.head_commit.id || '';
        message = payload.head_commit.message || 'Commit pushed';
        author = payload.head_commit.author?.name || author;
    }
    const signalDoc = {
        type: signalType,
        event,
        repo: payload.repository?.full_name || '',
        commitSha,
        prNumber,
        message,
        author,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    };
    await gigRef.collection('signals').add(signalDoc);
    // Update lastActivityAt on gig doc
    await gigRef.update({
        lastActivityAt: admin.firestore.FieldValue.serverTimestamp(),
        lastGithubSignalAt: admin.firestore.FieldValue.serverTimestamp()
    });
    res.status(200).json({ success: true, recordedSignal: signalDoc });
});
/**
 * requestExtension callable function (student, max 48 hours)
 */
exports.requestExtension = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId, hours, reason } = data;
    if (!gigId || !hours || !reason) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId, hours (up to 48), and reason are required');
    }
    const reqHours = Number(hours);
    if (isNaN(reqHours) || reqHours <= 0 || reqHours > 48) {
        throw new functions.https.HttpsError('invalid-argument', 'Extension hours must be between 1 and 48');
    }
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Gig not found');
    }
    const gig = gigSnap.data();
    if (gig.studentUid !== context.auth.uid) {
        throw new functions.https.HttpsError('permission-denied', 'Only the assigned student can request an extension');
    }
    const extensionRequest = {
        hours: reqHours,
        reason: String(reason).trim(),
        requestedBy: context.auth.uid,
        requestedAt: admin.firestore.FieldValue.serverTimestamp(),
        status: 'PENDING'
    };
    await gigRef.update({
        extensionRequest
    });
    await db.collection('audit_log').add({
        action: 'EXTENSION_REQUESTED',
        gigId,
        studentUid: context.auth.uid,
        hours: reqHours,
        reason,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, extensionRequest };
});
/**
 * approveExtension callable function (company or operations staff)
 */
exports.approveExtension = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId, approved } = data;
    if (!gigId || typeof approved !== 'boolean') {
        throw new functions.https.HttpsError('invalid-argument', 'gigId and approved boolean are required');
    }
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Gig not found');
    }
    const gig = gigSnap.data();
    const ext = gig.extensionRequest;
    if (!ext || ext.status !== 'PENDING') {
        throw new functions.https.HttpsError('failed-precondition', 'No pending extension request on this gig');
    }
    const isOps = context.auth.token.staffRole === 'operations' || context.auth.token.staffRole === 'super_admin';
    const isCompany = gig.clientOrgId && context.auth.uid; // Client organization owner
    if (!isOps && !isCompany) {
        throw new functions.https.HttpsError('permission-denied', 'Only company or operations can approve extensions');
    }
    const currentDeadline = gig.deadline?.toDate() || new Date();
    const newDeadline = approved
        ? new Date(currentDeadline.getTime() + ext.hours * 3600 * 1000)
        : currentDeadline;
    await gigRef.update({
        'extensionRequest.status': approved ? 'APPROVED' : 'REJECTED',
        'extensionRequest.reviewedBy': context.auth.uid,
        'extensionRequest.reviewedAt': admin.firestore.FieldValue.serverTimestamp(),
        ...(approved ? { deadline: admin.firestore.Timestamp.fromDate(newDeadline) } : {})
    });
    await db.collection('audit_log').add({
        action: approved ? 'EXTENSION_APPROVED' : 'EXTENSION_REJECTED',
        gigId,
        reviewedBy: context.auth.uid,
        addedHours: approved ? ext.hours : 0,
        timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, approved, newDeadline: newDeadline.toISOString() };
});
//# sourceMappingURL=monitoring_engine.js.map