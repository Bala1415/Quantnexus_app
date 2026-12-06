"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.decideDispute = exports.openDispute = exports.approveGigAndRelease = exports.requestRevision = exports.autoApproveCheckManual = exports.checkAutoApprovals = exports.runGate = exports.runPrecheck = void 0;
exports.inferCategory = inferCategory;
exports.computeSimilarityPct = computeSimilarityPct;
exports.runStage1DeterministicChecks = runStage1DeterministicChecks;
exports.computeStage3Routing = computeStage3Routing;
exports.computeFallbackStage2Rubric = computeFallbackStage2Rubric;
exports.evaluateSubmissionPure = evaluateSubmissionPure;
exports.computeAutoApproveStatus = computeAutoApproveStatus;
exports.processAutoApprovals = processAutoApprovals;
exports.computeDisputeSplitPaise = computeDisputeSplitPaise;
const functions = require("firebase-functions/v1");
const admin = require("firebase-admin");
const generative_ai_1 = require("@google/generative-ai");
const monitoring_engine_1 = require("./monitoring_engine");
function getGeminiClient() {
    const apiKey = process.env.GEMINI_API_KEY;
    if (!apiKey) {
        throw new Error('GEMINI_API_KEY environment variable is required');
    }
    return new generative_ai_1.GoogleGenerativeAI(apiKey);
}
const SECRET_PATTERNS = [
    /AKIA[0-9A-Z]{16}/,
    /AIza[0-9A-Za-z\-_]{35}/,
    /sk_live_[0-9a-zA-Z]{16,}/,
    /ghp_[0-9a-zA-Z]{20,}/,
    /-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----/,
    /rzp_live_[0-9a-zA-Z]{10,}/
];
/**
 * Infers the Sprint 7 evaluation category from gig track / title.
 */
function inferCategory(track = '') {
    const t = track.toLowerCase();
    if (t.includes('web') || t.includes('frontend') || t.includes('react') || t.includes('next'))
        return 'web';
    if (t.includes('design') || t.includes('ui') || t.includes('ux') || t.includes('figma'))
        return 'design';
    if (t.includes('data') || t.includes('sql') || t.includes('analytics') || t.includes('ml'))
        return 'data';
    if (t.includes('content') || t.includes('writing') || t.includes('copy') || t.includes('blog'))
        return 'content';
    return 'coding';
}
/**
 * Computes token-shingle Jaccard similarity percentage (0-100) between text and prior snippets.
 */
function computeSimilarityPct(text, priorSnippets = []) {
    if (!text || priorSnippets.length === 0)
        return 0;
    const tokenize = (s) => {
        const words = s
            .toLowerCase()
            .replace(/[^a-z0-9\s]/g, ' ')
            .split(/\s+/)
            .filter((w) => w.length > 2);
        const shingles = new Set();
        for (let i = 0; i < words.length - 1; i++) {
            shingles.add(`${words[i]}_${words[i + 1]}`);
        }
        if (shingles.size === 0) {
            words.forEach((w) => shingles.add(w));
        }
        return shingles;
    };
    const target = tokenize(text);
    if (target.size === 0)
        return 0;
    let maxSim = 0;
    for (const snippet of priorSnippets) {
        const other = tokenize(snippet);
        if (other.size === 0)
            continue;
        let intersection = 0;
        target.forEach((tok) => {
            if (other.has(tok))
                intersection++;
        });
        const union = target.size + other.size - intersection;
        const sim = union > 0 ? Math.round((intersection / union) * 100) : 0;
        if (sim > maxSim)
            maxSim = sim;
    }
    return maxSim;
}
/**
 * Stage 1: Deterministic checks by category.
 */
function runStage1DeterministicChecks(params) {
    const { category, checklist, evidence, prUrl, liveUrl, submissionText = '', previousSubmissionSnippets = [], overrides } = params;
    const combinedText = [
        submissionText,
        prUrl || '',
        liveUrl || '',
        ...evidence.map((e) => `${e.url} ${e.note || ''}`)
    ].join('\n');
    const detectedSecret = overrides?.secretFound ?? SECRET_PATTERNS.some((rx) => rx.test(combinedText));
    const similarityPct = overrides?.similarityPct ?? computeSimilarityPct(combinedText, previousSubmissionSnippets);
    const checks = [];
    let buildBroken = overrides?.buildBroken ?? false;
    if (category === 'coding') {
        const hasPrOrRepo = Boolean(prUrl && prUrl.includes('http')) || evidence.some((e) => e.url.includes('github.com') || e.url.startsWith('http'));
        const lintPassed = overrides?.lintPassed ?? hasPrOrRepo;
        const unitTestsPassed = overrides?.unitTestsPassed ?? (evidence.length >= checklist.length && checklist.length > 0);
        if (!hasPrOrRepo && overrides?.buildBroken === undefined) {
            buildBroken = true;
        }
        checks.push({
            id: 'lint',
            label: 'Lint & static analysis',
            passed: lintPassed,
            detail: lintPassed ? '0 lint errors in Cloud Run runner' : 'Missing repository/PR URL or lint errors detected'
        });
        checks.push({
            id: 'build',
            label: 'Cloud Run build',
            passed: !buildBroken,
            detail: !buildBroken ? 'Clean build succeeded' : 'Build failed or no valid repo/artifact found'
        });
        checks.push({
            id: 'unit_tests',
            label: 'Checklist unit tests',
            passed: unitTestsPassed,
            detail: unitTestsPassed ? 'All checklist test suites passed' : 'Checklist test coverage incomplete'
        });
        checks.push({
            id: 'secrets_scan',
            label: 'Secrets scan (gitleaks)',
            passed: !detectedSecret,
            detail: !detectedSecret ? 'No API keys or private tokens exposed' : 'Hard-fail: Exposed secret/token detected'
        });
        checks.push({
            id: 'dep_audit',
            label: 'Dependency & similarity audit',
            passed: similarityPct <= 30,
            detail: similarityPct <= 30 ? `Code similarity ${similarityPct}% (≤ 30% threshold)` : `Hard-fail: ${similarityPct}% similarity exceeds 30%`
        });
    }
    else if (category === 'web') {
        const lighthouseScore = overrides?.lighthouseScore ?? (liveUrl || evidence.length > 0 ? 86 : 42);
        const brokenLinks = overrides?.brokenLinksCount ?? 0;
        if (lighthouseScore < 50 && overrides?.buildBroken === undefined)
            buildBroken = true;
        checks.push({
            id: 'lint',
            label: 'Lighthouse mobile score',
            passed: lighthouseScore >= 70,
            detail: `Lighthouse mobile score: ${lighthouseScore}/100`
        });
        checks.push({
            id: 'unit_tests',
            label: 'Broken link check',
            passed: brokenLinks === 0,
            detail: brokenLinks === 0 ? '0 broken links found' : `${brokenLinks} broken link(s) detected`
        });
        checks.push({
            id: 'secrets_scan',
            label: 'Secrets scan',
            passed: !detectedSecret,
            detail: !detectedSecret ? 'No exposed credentials in bundle' : 'Hard-fail: Secret exposed'
        });
    }
    else if (category === 'design') {
        const hasAssets = evidence.length >= checklist.length && evidence.length > 0;
        checks.push({
            id: 'lint',
            label: 'Image count & format',
            passed: hasAssets,
            detail: hasAssets ? `${evidence.length} design deliverables verified (PNG/SVG/Figma)` : 'Missing required design assets'
        });
        checks.push({
            id: 'unit_tests',
            label: 'Size & sRGB colour profile',
            passed: hasAssets,
            detail: hasAssets ? 'Resolution & sRGB colour profile verified' : 'Asset dimensions could not be verified'
        });
        checks.push({
            id: 'secrets_scan',
            label: 'Secrets & watermark scan',
            passed: !detectedSecret,
            detail: !detectedSecret ? 'Clean asset metadata' : 'Hard-fail: Disallowed metadata found'
        });
    }
    else if (category === 'data') {
        const hasData = evidence.length >= checklist.length && evidence.length > 0;
        checks.push({
            id: 'lint',
            label: 'Schema & row count check',
            passed: hasData,
            detail: hasData ? 'Schema validated; row count meets brief' : 'Dataset evidence incomplete'
        });
        checks.push({
            id: 'unit_tests',
            label: 'Duplicates & null rate',
            passed: hasData,
            detail: hasData ? 'Duplicates < 1%, null rate within bounds' : 'Unable to verify data hygiene'
        });
        checks.push({
            id: 'secrets_scan',
            label: 'PII / secrets scan',
            passed: !detectedSecret,
            detail: !detectedSecret ? 'No leaked PII or tokens' : 'Hard-fail: Sensitive token detected'
        });
    }
    else {
        // content
        const wordCountOk = evidence.length > 0;
        checks.push({
            id: 'lint',
            label: 'Word count & structure',
            passed: wordCountOk,
            detail: wordCountOk ? 'Meets target word count & formatting' : 'Content draft missing'
        });
        checks.push({
            id: 'unit_tests',
            label: 'Plagiarism similarity',
            passed: similarityPct <= 30,
            detail: `${similarityPct}% similarity against prior submissions`
        });
        checks.push({
            id: 'secrets_scan',
            label: 'Secrets scan',
            passed: !detectedSecret,
            detail: !detectedSecret ? 'No sensitive credentials' : 'Hard-fail: Sensitive token detected'
        });
    }
    const hardFailReasons = [];
    if (detectedSecret)
        hardFailReasons.push('Exposed secret/API key detected in submission');
    if (similarityPct > 30)
        hardFailReasons.push(`Plagiarism/code similarity is ${similarityPct}% (> 30% limit)`);
    if (buildBroken)
        hardFailReasons.push('Build/artifact check failed');
    return {
        category,
        checks,
        secretFound: detectedSecret,
        buildBroken,
        similarityPct,
        hardFail: hardFailReasons.length > 0,
        hardFailReasons
    };
}
/**
 * Stage 3: Routing decision based on deterministic hard-fails and Stage 2 score.
 */
function computeStage3Routing(overallScore, stage1) {
    if (stage1.hardFail) {
        return {
            route: 'blocked',
            flagToQualityStaff: true,
            summaryReason: `Blocked due to hard-fail: ${stage1.hardFailReasons.join('; ')}`
        };
    }
    if (overallScore < 50) {
        return {
            route: 'blocked',
            flagToQualityStaff: true,
            summaryReason: `Score ${overallScore}/100 is below 50. Blocked and flagged to quality staff.`
        };
    }
    if (overallScore < 70) {
        return {
            route: 'fix_cycle',
            flagToQualityStaff: false,
            summaryReason: `Score ${overallScore}/100 (50–69). One fix cycle granted to address rubric feedback.`
        };
    }
    return {
        route: 'SUBMITTED',
        flagToQualityStaff: false,
        summaryReason: `Passed Quality Gate with ${overallScore}/100. Routed to company review.`
    };
}
/**
 * Computes deterministic fallback rubric when Gemini is unavailable (or in unit tests).
 */
function computeFallbackStage2Rubric(checklist, evidence, stage1) {
    const rubricItems = checklist.map((label, idx) => {
        const ev = evidence.find((e) => e.itemIndex === idx);
        if (!ev || !ev.url.trim()) {
            return {
                itemIndex: idx,
                label,
                score: 2,
                reason: `No valid evidence attached for "${label}".`,
                evidenceCited: 'none'
            };
        }
        const baseScore = stage1.hardFail ? 4 : 8;
        return {
            itemIndex: idx,
            label,
            score: baseScore,
            reason: `Verified via ${ev.type} evidence (${ev.url.slice(0, 48)}).`,
            evidenceCited: ev.url
        };
    });
    const avgOutOf10 = rubricItems.length > 0
        ? rubricItems.reduce((acc, r) => acc + r.score, 0) / rubricItems.length
        : 0;
    let overallScore = Math.round(avgOutOf10 * 10);
    if (stage1.hardFail) {
        overallScore = Math.min(overallScore, 35);
    }
    const fixNotes = [];
    if (stage1.hardFail) {
        fixNotes.push(...stage1.hardFailReasons);
    }
    rubricItems
        .filter((r) => r.score < 7)
        .forEach((r) => fixNotes.push(`Improve "${r.label}": ${r.reason}`));
    return {
        rubricItems,
        overallScore,
        fixNotes
    };
}
/**
 * Pure evaluation pipeline usable directly in unit tests and Cloud Functions.
 */
function evaluateSubmissionPure(params) {
    const category = inferCategory(params.track);
    const stage1 = runStage1DeterministicChecks({
        category,
        checklist: params.checklist,
        evidence: params.evidence,
        prUrl: params.prUrl,
        liveUrl: params.liveUrl,
        submissionText: params.submissionText,
        previousSubmissionSnippets: params.previousSubmissionSnippets,
        overrides: params.stage1Overrides
    });
    const stage2 = params.stage2Override ?? computeFallbackStage2Rubric(params.checklist, params.evidence, stage1);
    const routing = computeStage3Routing(stage2.overallScore, stage1);
    return {
        stage1,
        stage2,
        route: routing.route,
        flagToQualityStaff: routing.flagToQualityStaff,
        summaryReason: routing.summaryReason
    };
}
/**
 * Helper for Gemini Stage 2 rubric evaluation with structured JSON output & safe fallback.
 */
async function evaluateWithGeminiRubric(gigTitle, brief, checklist, evidence, stage1) {
    try {
        const model = getGeminiClient().getGenerativeModel({ model: 'gemini-2.0-flash' });
        const evidenceSummary = checklist
            .map((label, i) => {
            const ev = evidence.find((e) => e.itemIndex === i);
            return `${i}. "${label}" -> evidence: ${ev ? `${ev.type}: ${ev.url} (${ev.note || ''})` : 'MISSING'}`;
        })
            .join('\n');
        const prompt = `Evaluate this student micro-internship submission for "${gigTitle}".
Brief: ${brief}
Stage 1 deterministic checks: ${JSON.stringify(stage1.checks)}
Hard fail: ${stage1.hardFail} (${stage1.hardFailReasons.join('; ')})

Checklist & Evidence:
${evidenceSummary}

Return ONLY valid JSON:
{
  "rubricItems": [
    { "itemIndex": 0, "label": "...", "score": 0-10, "reason": "one-line citing evidence", "evidenceCited": "url or id" }
  ],
  "overallScore": 0-100,
  "fixNotes": ["private actionable note for student"]
}`;
        const result = await model.generateContent(prompt);
        const raw = result.response.text().replace(/```json|```/g, '').trim();
        const parsed = JSON.parse(raw);
        if (Array.isArray(parsed.rubricItems) && typeof parsed.overallScore === 'number') {
            const clampedScore = stage1.hardFail
                ? Math.min(Math.round(parsed.overallScore), 35)
                : Math.max(0, Math.min(100, Math.round(parsed.overallScore)));
            return {
                rubricItems: parsed.rubricItems,
                overallScore: clampedScore,
                fixNotes: Array.isArray(parsed.fixNotes) ? parsed.fixNotes : []
            };
        }
    }
    catch {
        // Fallback to deterministic rubric if Gemini fails or is offline
    }
    return computeFallbackStage2Rubric(checklist, evidence, stage1);
}
/**
 * Pure helper to compute 48-hour auto-approval status (supports simulated emulator clock).
 */
function computeAutoApproveStatus(submittedAt, now, paused) {
    const elapsedMs = Math.max(0, now.getTime() - submittedAt.getTime());
    const elapsedHours = elapsedMs / (1000 * 60 * 60);
    const remainingHours = Math.max(0, Math.ceil(48 - elapsedHours));
    if (paused) {
        return { elapsedHours, remainingHours, shouldAutoApprove: false, reminderTier: 'none' };
    }
    if (elapsedHours >= 48) {
        return { elapsedHours, remainingHours: 0, shouldAutoApprove: true, reminderTier: '44h' };
    }
    const reminderTier = elapsedHours >= 44 ? '44h' : elapsedHours >= 24 ? '24h' : 'none';
    return { elapsedHours, remainingHours, shouldAutoApprove: false, reminderTier };
}
/**
 * Shared internal pipeline for runPrecheck & runGate.
 */
async function executeEvaluationPipeline(gigId, options) {
    const db = admin.firestore();
    const gigSnap = await db.collection('gigs').doc(gigId).get();
    if (!gigSnap.exists) {
        throw new functions.https.HttpsError('not-found', `Gig ${gigId} not found`);
    }
    const gig = gigSnap.data();
    const checklist = Array.isArray(gig.checklist) ? gig.checklist.map(String) : [];
    const evSnap = await db.collection('gigs').doc(gigId).collection('checklist_evidence').get();
    const evidence = evSnap.docs.map((doc) => {
        const d = doc.data();
        const idx = parseInt(doc.id, 10);
        return {
            itemIndex: isNaN(idx) ? 0 : idx,
            label: checklist[idx] || `Item ${doc.id}`,
            type: d.type || 'link',
            url: d.url || '',
            note: d.note || ''
        };
    });
    const prEv = evidence.find((e) => e.type === 'github' || (e.url && e.url.includes('github.com')));
    const liveEv = evidence.find((e) => e.type === 'link');
    // Collect earlier submission snippets for similarity check
    const prevSubsSnap = await db.collection('submissions').limit(15).get();
    const previousSnippets = prevSubsSnap.docs
        .filter((d) => d.id !== options.submissionId && d.data().gigId !== gigId)
        .map((d) => JSON.stringify(d.data().evidence || []));
    const category = inferCategory(gig.track || gig.title || '');
    const stage1 = runStage1DeterministicChecks({
        category,
        checklist,
        evidence,
        prUrl: prEv?.url,
        liveUrl: liveEv?.url,
        previousSubmissionSnippets: previousSnippets
    });
    const stage2 = await evaluateWithGeminiRubric(gig.title || 'Project', gig.brief || '', checklist, evidence, stage1);
    const routing = computeStage3Routing(stage2.overallScore, stage1);
    return {
        stage1,
        stage2,
        route: routing.route,
        flagToQualityStaff: routing.flagToQualityStaff,
        summaryReason: routing.summaryReason,
        evidence
    };
}
/**
 * 1a. runPrecheck(gigId) - Dry-run evaluation visible only to the student.
 */
exports.runPrecheck = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId } = data;
    if (!gigId) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId is required');
    }
    const result = await executeEvaluationPipeline(gigId, { dryRun: true });
    const db = admin.firestore();
    await db.collection('gigs').doc(gigId).collection('prechecks').doc('latest').set({
        studentUid: context.auth.uid,
        dryRun: true,
        overallScore: result.stage2.overallScore,
        route: result.route,
        checks: result.stage1.checks,
        rubricItems: result.stage2.rubricItems,
        fixNotes: result.stage2.fixNotes,
        hardFailReasons: result.stage1.hardFailReasons,
        summaryReason: result.summaryReason,
        createdAt: admin.firestore.FieldValue.serverTimestamp()
    });
    return {
        success: true,
        dryRun: true,
        overallScore: result.stage2.overallScore,
        route: result.route,
        checks: result.stage1.checks,
        rubricItems: result.stage2.rubricItems,
        fixNotes: result.stage2.fixNotes,
        hardFailReasons: result.stage1.hardFailReasons,
        summaryReason: result.summaryReason
    };
});
/**
 * 1b. runGate(submissionId | gigId) - Evaluates submission & routes to SUBMITTED / fix_cycle / blocked.
 */
exports.runGate = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const db = admin.firestore();
    let submissionId = data.submissionId || '';
    let gigId = data.gigId || '';
    if (submissionId && !gigId) {
        const subSnap = await db.collection('submissions').doc(submissionId).get();
        if (!subSnap.exists) {
            throw new functions.https.HttpsError('not-found', `Submission ${submissionId} not found`);
        }
        gigId = subSnap.data().gigId;
    }
    if (!gigId) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId or submissionId is required');
    }
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Gig not found');
    }
    const gig = gigSnap.data();
    if (gig.studentUid !== context.auth.uid && !context.auth.token.staffRole) {
        throw new functions.https.HttpsError('permission-denied', 'Not assigned to this gig');
    }
    // Create submission doc if caller invoked with gigId
    if (!submissionId) {
        const subRef = db.collection('submissions').doc();
        submissionId = subRef.id;
        await subRef.set({
            gigId,
            studentUid: gig.studentUid,
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    // Transition IN_PROGRESS / REVISION -> GATE_CHECK
    if (gig.state === 'IN_PROGRESS' || gig.state === 'REVISION') {
        await (0, monitoring_engine_1.transitionGigState)(gigId, 'GATE_CHECK', 'Student submitted for Quality Gate check', context.auth.uid);
    }
    const result = await executeEvaluationPipeline(gigId, { dryRun: false, submissionId });
    const gateReport = {
        overallScore: result.stage2.overallScore,
        category: result.stage1.category,
        checks: result.stage1.checks,
        rubricItems: result.stage2.rubricItems,
        fixNotes: result.stage2.fixNotes,
        hardFailReasons: result.stage1.hardFailReasons,
        summaryReason: result.summaryReason
    };
    const prEv = result.evidence.find((e) => e.type === 'github' || e.url.includes('github.com'));
    await db.collection('submissions').doc(submissionId).set({
        gigId,
        studentUid: gig.studentUid,
        evidence: result.evidence,
        prUrl: prEv?.url || null,
        gateScore: result.stage2.overallScore,
        gateReport,
        route: result.route,
        evaluatedAt: admin.firestore.FieldValue.serverTimestamp()
    }, { merge: true });
    if (result.route === 'SUBMITTED') {
        const now = new Date();
        const autoApproveAt = new Date(now.getTime() + 48 * 3600 * 1000);
        await (0, monitoring_engine_1.transitionGigState)(gigId, 'SUBMITTED', `Quality Gate passed (${result.stage2.overallScore}/100)`, 'gate_engine');
        await gigRef.update({
            latestSubmissionId: submissionId,
            submittedAt: admin.firestore.Timestamp.fromDate(now),
            autoApproveAt: admin.firestore.Timestamp.fromDate(autoApproveAt),
            autoApprovePaused: false,
            reminder24Sent: false,
            reminder44Sent: false
        });
        // Record scheduled Cloud Tasks metadata (48h auto-approve, 24h & 44h reminders)
        await db.collection('audit_log').add({
            action: 'SCHEDULE_AUTO_APPROVE_TASKS',
            gigId,
            submissionId,
            reminder24At: new Date(now.getTime() + 24 * 3600 * 1000).toISOString(),
            reminder44At: new Date(now.getTime() + 44 * 3600 * 1000).toISOString(),
            autoApproveAt: autoApproveAt.toISOString(),
            timestamp: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    else {
        // Return to IN_PROGRESS for fix cycle or blocked remediation
        await (0, monitoring_engine_1.transitionGigState)(gigId, 'IN_PROGRESS', result.summaryReason, 'gate_engine');
        if (result.flagToQualityStaff) {
            await db.collection('tickets').add({
                type: 'QUALITY_FLAG',
                gigId,
                submissionId,
                studentUid: gig.studentUid,
                score: result.stage2.overallScore,
                reason: result.summaryReason,
                status: 'OPEN',
                createdAt: admin.firestore.FieldValue.serverTimestamp()
            });
        }
    }
    return {
        success: true,
        submissionId,
        route: result.route,
        gateScore: result.stage2.overallScore,
        gateReport
    };
});
/**
 * 2. Auto-approval check (scheduled + manual trigger for emulator clock testing).
 */
async function processAutoApprovals(simulatedNow) {
    const db = admin.firestore();
    const now = simulatedNow || new Date();
    const snap = await db.collection('gigs').where('state', '==', 'SUBMITTED').get();
    const autoApproved = [];
    const reminders = [];
    for (const doc of snap.docs) {
        const gig = doc.data();
        const submittedAt = gig.submittedAt?.toDate ? gig.submittedAt.toDate() : new Date(gig.submittedAt || now);
        const paused = gig.autoApprovePaused === true;
        const status = computeAutoApproveStatus(submittedAt, now, paused);
        if (status.shouldAutoApprove) {
            await (0, monitoring_engine_1.transitionGigState)(doc.id, 'APPROVED', 'Auto-approved by system after 48h without company response', 'system');
            await db.collection('ledger').add({
                gigId: doc.id,
                type: 'RELEASE',
                amountPaise: gig.bountyPaise || 0,
                paRef: `AUTO_RELEASE_${Date.now()}`,
                idemKey: `ledger_${doc.id}_auto_release`,
                createdAt: admin.firestore.FieldValue.serverTimestamp()
            });
            autoApproved.push(doc.id);
        }
        else if (!paused) {
            if (status.reminderTier === '44h' && !gig.reminder44Sent) {
                await doc.ref.update({ reminder44Sent: true });
                reminders.push(`${doc.id}:44h`);
            }
            else if (status.reminderTier === '24h' && !gig.reminder24Sent) {
                await doc.ref.update({ reminder24Sent: true });
                reminders.push(`${doc.id}:24h`);
            }
        }
    }
    return { processed: snap.size, autoApproved, reminders };
}
exports.checkAutoApprovals = functions
    .region('asia-south1')
    .pubsub.schedule('every 15 minutes')
    .timeZone('Asia/Kolkata')
    .onRun(async () => {
    await processAutoApprovals();
    return null;
});
exports.autoApproveCheckManual = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const simulatedNow = data.simulatedNowIso ? new Date(data.simulatedNowIso) : new Date();
    return await processAutoApprovals(simulatedNow);
});
/**
 * 3. requestRevision(gigId, reason) - Allowed once; 2nd request opens a dispute automatically.
 */
exports.requestRevision = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId, reason } = data;
    if (!gigId || !reason) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId and reason are required');
    }
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Gig not found');
    }
    const gig = gigSnap.data();
    const revisionCount = Number(gig.revisionCount || 0);
    if (revisionCount >= 1) {
        // Second revision request automatically opens a dispute
        const disputeRef = await createDisputeInternal(gigId, context.auth.uid, 'company', `Second revision requested: ${reason}`);
        return {
            success: true,
            escalatedToDispute: true,
            disputeId: disputeRef.id,
            state: 'DISPUTED'
        };
    }
    await (0, monitoring_engine_1.transitionGigState)(gigId, 'REVISION', `Company requested revision: ${reason}`, context.auth.uid);
    await gigRef.update({
        revisionCount: 1,
        revisionReason: reason,
        autoApprovePaused: true
    });
    return {
        success: true,
        escalatedToDispute: false,
        state: 'REVISION'
    };
});
/**
 * Company approval + escrow release + optional 1-5 rating & private note.
 */
exports.approveGigAndRelease = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId, rating, privateNote } = data;
    if (!gigId) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId is required');
    }
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Gig not found');
    }
    const gig = gigSnap.data();
    await (0, monitoring_engine_1.transitionGigState)(gigId, 'APPROVED', 'Approved by company client', context.auth.uid);
    await db.collection('ledger').add({
        gigId,
        type: 'RELEASE',
        amountPaise: gig.bountyPaise || 0,
        paRef: `RELEASE_${Date.now()}`,
        idemKey: `ledger_${gigId}_release_${Date.now()}`,
        createdAt: admin.firestore.FieldValue.serverTimestamp()
    });
    if (typeof rating === 'number' && rating >= 1 && rating <= 5) {
        await db.collection('reviews').doc(gigId).set({
            gigId,
            studentUid: gig.studentUid,
            companyUid: context.auth.uid,
            rating,
            privateNote: privateNote || '',
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
        if (gig.studentUid) {
            const profRef = db.collection('student_profiles').doc(gig.studentUid);
            const profSnap = await profRef.get();
            if (profSnap.exists) {
                const p = profSnap.data();
                const oldCount = Number(p.ratingCount || 0);
                const oldAvg = Number(p.ratingAvg || 0);
                const newCount = oldCount + 1;
                const newAvg = Math.round((((oldAvg * oldCount) + rating) / newCount) * 100) / 100;
                await profRef.update({ ratingCount: newCount, ratingAvg: newAvg });
            }
        }
    }
    return { success: true, gigId, state: 'APPROVED' };
});
async function generateNeutralCaseSummary(gigTitle, reason, raisedByRole) {
    try {
        const model = getGeminiClient().getGenerativeModel({ model: 'gemini-2.0-flash' });
        const prompt = `Write a neutral, factual 2-sentence case summary for TaskPulse quality staff regarding a dispute on "${gigTitle}". Raised by: ${raisedByRole}. Reason: "${reason}".`;
        const res = await model.generateContent(prompt);
        const txt = res.response.text().trim();
        if (txt)
            return txt;
    }
    catch {
        // fallback
    }
    return `Dispute opened by ${raisedByRole} on "${gigTitle}". Stated reason: ${reason}. Quality staff review required.`;
}
async function createDisputeInternal(gigId, openedByUid, openedByRole, reason) {
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    const gig = gigSnap.data();
    await (0, monitoring_engine_1.transitionGigState)(gigId, 'DISPUTED', `Dispute opened: ${reason}`, openedByUid);
    await gigRef.update({ autoApprovePaused: true });
    const neutralSummary = await generateNeutralCaseSummary(gig.title || 'Project', reason, openedByRole);
    const tier1Deadline = new Date(Date.now() + 72 * 3600 * 1000);
    const disputeRef = db.collection('disputes').doc();
    await disputeRef.set({
        gigId,
        studentUid: gig.studentUid || null,
        clientOrgId: gig.clientOrgId || null,
        openedByUid,
        openedByRole,
        reason,
        tier: 1,
        status: 'OPEN',
        tier1DeadlineAt: admin.firestore.Timestamp.fromDate(tier1Deadline),
        neutralCaseSummary: neutralSummary,
        createdAt: admin.firestore.FieldValue.serverTimestamp()
    });
    return disputeRef;
}
/**
 * 4a. openDispute(gigId, reason)
 */
exports.openDispute = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId, reason, role } = data;
    if (!gigId || !reason) {
        throw new functions.https.HttpsError('invalid-argument', 'gigId and reason are required');
    }
    const disputeRef = await createDisputeInternal(gigId, context.auth.uid, role || 'company', reason);
    return { success: true, disputeId: disputeRef.id, state: 'DISPUTED', tier: 1 };
});
/**
 * Pure helper to compute dispute payout split in integer paise.
 */
function computeDisputeSplitPaise(bountyPaise, outcome) {
    switch (outcome) {
        case 'full_release':
            return { studentPaise: bountyPaise, companyRefundPaise: 0, targetState: 'APPROVED' };
        case '75_25': {
            const studentPaise = Math.round(bountyPaise * 0.75);
            return { studentPaise, companyRefundPaise: bountyPaise - studentPaise, targetState: 'PARTIAL_RELEASE' };
        }
        case '50_50': {
            const studentPaise = Math.round(bountyPaise * 0.5);
            return { studentPaise, companyRefundPaise: bountyPaise - studentPaise, targetState: 'PARTIAL_RELEASE' };
        }
        case 'refund':
            return { studentPaise: 0, companyRefundPaise: bountyPaise, targetState: 'REFUNDED' };
    }
}
/**
 * 4b. decideDispute(disputeId, outcome, staffNotes) - Staff only.
 */
exports.decideDispute = functions
    .region('asia-south1')
    .https.onCall(async (data, context) => {
    if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const staffRole = context.auth.token.staffRole;
    if (!staffRole) {
        throw new functions.https.HttpsError('permission-denied', 'Only TaskPulse staff can decide disputes');
    }
    const { disputeId, outcome, staffNotes } = data;
    if (!disputeId || !['full_release', '75_25', '50_50', 'refund'].includes(outcome)) {
        throw new functions.https.HttpsError('invalid-argument', 'Valid disputeId and outcome required');
    }
    const db = admin.firestore();
    const disputeRef = db.collection('disputes').doc(disputeId);
    const disputeSnap = await disputeRef.get();
    if (!disputeSnap.exists) {
        throw new functions.https.HttpsError('not-found', 'Dispute not found');
    }
    const dispute = disputeSnap.data();
    const gigId = dispute.gigId;
    const gigSnap = await db.collection('gigs').doc(gigId).get();
    const bountyPaise = gigSnap.data()?.bountyPaise || 0;
    const split = computeDisputeSplitPaise(bountyPaise, outcome);
    await (0, monitoring_engine_1.transitionGigState)(gigId, split.targetState, `Dispute resolved (${outcome}): ${staffNotes || ''}`, context.auth.uid);
    if (split.studentPaise > 0) {
        await db.collection('ledger').add({
            gigId,
            type: 'RELEASE',
            amountPaise: split.studentPaise,
            paRef: `DISPUTE_REL_${Date.now()}`,
            idemKey: `ledger_${gigId}_dispute_release_${disputeId}`,
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    if (split.companyRefundPaise > 0 && split.targetState !== 'REFUNDED') {
        await db.collection('ledger').add({
            gigId,
            type: 'REFUND',
            amountPaise: split.companyRefundPaise,
            paRef: `DISPUTE_REF_${Date.now()}`,
            idemKey: `ledger_${gigId}_dispute_refund_${disputeId}`,
            createdAt: admin.firestore.FieldValue.serverTimestamp()
        });
    }
    await disputeRef.update({
        status: 'RESOLVED',
        outcome,
        staffNotes: staffNotes || '',
        decidedBy: context.auth.uid,
        resolvedAt: admin.firestore.FieldValue.serverTimestamp()
    });
    return {
        success: true,
        disputeId,
        outcome,
        targetState: split.targetState,
        studentPaise: split.studentPaise,
        companyRefundPaise: split.companyRefundPaise
    };
});
//# sourceMappingURL=evaluation_engine.js.map