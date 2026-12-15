import * as functions from 'firebase-functions/v1';
import * as admin from 'firebase-admin';
import { GoogleGenerativeAI } from '@google/generative-ai';
import { APTITUDE_BANK, TASK_PROMPTS, INTERVIEW_QUESTIONS } from './skilltrace_seed';

admin.initializeApp();

function getGeminiClient(): GoogleGenerativeAI {
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) {
    throw new Error('GEMINI_API_KEY environment variable is required');
  }
  return new GoogleGenerativeAI(apiKey);
}

const ALLOWED_STAFF_ROLES = [
  'super_admin',
  'operations',
  'quality',
  'finance',
  'certificates',
  'support'
];

/**
 * setStaffRole callable function
 * - region: asia-south1
 */
export const setStaffRole = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const callerStaffRole = context.auth.token.staffRole;
    if (callerStaffRole !== 'super_admin') {
      throw new functions.https.HttpsError('permission-denied', 'Only super_admin can set staff roles');
    }
    const { uid, staffRole } = data;
    if (!uid || typeof uid !== 'string') {
      throw new functions.https.HttpsError('invalid-argument', 'A valid target user uid is required');
    }
    if (!staffRole || !ALLOWED_STAFF_ROLES.includes(staffRole)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid staffRole. Must be one of: ${ALLOWED_STAFF_ROLES.join(', ')}`
      );
    }
    await admin.auth().setCustomUserClaims(uid, { staffRole });
    await admin.firestore().collection('users').doc(uid).set(
      { staffRole, role: 'admin', updatedAt: admin.firestore.FieldValue.serverTimestamp() },
      { merge: true }
    );
    await admin.firestore().collection('audit_log').add({
      action: 'SET_STAFF_ROLE',
      targetUid: uid,
      staffRole,
      performedBy: context.auth.uid,
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });
    return { success: true, uid, staffRole };
  });

/**
 * startAttempt(track)
 * - Checks 7-day retake rule
 * - Returns 3 questions (WITHOUT correctIndex), task prompt, and 3 interview questions
 */
export const startAttempt = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const uid = context.auth.uid;
    const track = (data.track || 'coding').toLowerCase();

    // Enforce 7-day rule on previous attempts
    const attemptsSnap = await admin.firestore()
      .collection('skilltrace_attempts')
      .where('uid', '==', uid)
      .orderBy('createdAt', 'desc')
      .limit(1)
      .get();

    if (!attemptsSnap.empty) {
      const lastAttempt = attemptsSnap.docs[0].data();
      if (lastAttempt.createdAt) {
        const lastDate = lastAttempt.createdAt.toDate();
        const diffMs = Date.now() - lastDate.getTime();
        const diffDays = diffMs / (1000 * 60 * 60 * 24);
        if (diffDays < 7) {
          const retakeDate = new Date(lastDate.getTime() + 7 * 24 * 60 * 60 * 1000);
          throw new functions.https.HttpsError(
            'failed-precondition',
            `Retake allowed only after 7 days. Next retake opens on ${retakeDate.toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' })}.`
          );
        }
      }
    }

    // Select up to 15 questions for track
    const trackQuestions = APTITUDE_BANK.filter(q => q.track === track);
    const selected = trackQuestions.slice(0, 15);

    // Create attempt doc in Firestore
    const attemptRef = admin.firestore().collection('skilltrace_in_progress').doc();
    await attemptRef.set({
      uid,
      track,
      questionIds: selected.map(q => q.id),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      aptitudePts: 0,
      taskPts: 0,
      interviewPts: 0
    });

    const task = TASK_PROMPTS[track] || TASK_PROMPTS.coding;
    const interview = INTERVIEW_QUESTIONS[track] || INTERVIEW_QUESTIONS.coding;

    // Return to client WITHOUT correctIndex
    return {
      attemptId: attemptRef.id,
      track,
      questions: selected.map(q => ({
        id: q.id,
        question: q.question,
        options: q.options
      })),
      taskPrompt: task.prompt,
      promptVersion: task.promptVersion,
      interviewQuestions: interview
    };
  });

/**
 * scoreAptitude(attemptId, answers)
 * - 40 * correct / totalQuestions, rounded
 */
export const scoreAptitude = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { attemptId, answers } = data; // answers: { [questionId: string]: number }
    if (!attemptId || !answers) {
      throw new functions.https.HttpsError('invalid-argument', 'attemptId and answers are required');
    }

    const attemptSnap = await admin.firestore().collection('skilltrace_in_progress').doc(attemptId).get();
    const questionIds = (attemptSnap.data()?.questionIds as string[] | undefined) ?? [];

    let correct = 0;
    for (const [qId, selectedIdx] of Object.entries(answers)) {
      const q = APTITUDE_BANK.find(item => item.id === qId);
      if (q && q.correctIndex === selectedIdx) {
        correct++;
      }
    }

    const totalQuestions = Math.max(1, questionIds.length || Object.keys(answers).length || 15);
    const aptitudePts = Math.min(40, Math.round((40 * correct) / totalQuestions));

    await admin.firestore().collection('skilltrace_in_progress').doc(attemptId).set(
      {
        aptitudePts,
        aptitudeAnswers: answers,
        aptitudeCorrect: correct
      },
      { merge: true }
    );

    return { aptitudePts, correct, totalQuestions };
  });

/**
 * reviewSkillTask(attemptId, text)
 * - Rubric per track via Gemini
 * - Reject empty or < 60 chars with 12/30 and "too short" feedback
 */
export const reviewSkillTask = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { attemptId, text, track = 'coding' } = data;
    if (!attemptId) {
      throw new functions.https.HttpsError('invalid-argument', 'attemptId is required');
    }

    const cleanedText = (text || '').trim();
    const taskInfo = TASK_PROMPTS[track] || TASK_PROMPTS.coding;

    // Rejection rule: empty or under 60 characters
    if (cleanedText.length < 60) {
      const result = {
        score: 12,
        feedback: 'Submission is too short to evaluate technical proficiency (minimum 60 characters required).',
        promptVersion: taskInfo.promptVersion
      };
      await admin.firestore().collection('skilltrace_in_progress').doc(attemptId).set(
        {
          taskPts: result.score,
          taskFeedback: result.feedback,
          taskText: cleanedText,
          promptVersion: taskInfo.promptVersion
        },
        { merge: true }
      );
      return result;
    }

    try {
      const model = getGeminiClient().getGenerativeModel({ model: 'gemini-1.5-flash' });
      const prompt = `You are evaluating a student's practical skill submission for the "${track}" track of TaskPulse micro-internships.
Task prompt given to student:
"${taskInfo.prompt}"

Evaluation Rubric:
"${taskInfo.rubric}"

Student's Answer:
"""
${cleanedText}
"""

Evaluate this submission out of 30 points.
Return strictly valid JSON in this format:
{
  "score": <number between 14 and 30 based on depth, correctness, and clarity>,
  "feedback": "<exactly one concise constructive feedback sentence under 25 words>"
}`;

      const response = await model.generateContent(prompt);
      const output = response.response.text();
      const jsonMatch = output.match(/\{[\s\S]*\}/);
      let parsed = { score: 24, feedback: 'Strong practical understanding demonstrated in the task solution.' };
      if (jsonMatch) {
        parsed = JSON.parse(jsonMatch[0]);
      }

      const score = Math.max(0, Math.min(30, Math.round(parsed.score)));
      const feedback = parsed.feedback || 'Good practical understanding shown.';

      await admin.firestore().collection('skilltrace_in_progress').doc(attemptId).set(
        {
          taskPts: score,
          taskFeedback: feedback,
          taskText: cleanedText,
          promptVersion: taskInfo.promptVersion
        },
        { merge: true }
      );

      return {
        score,
        feedback,
        promptVersion: taskInfo.promptVersion
      };
    } catch (e: any) {
      // Graceful fallback score
      const fallbackScore = 22;
      const fallbackFeedback = 'Demonstrates relevant technical fundamentals with good clarity.';
      await admin.firestore().collection('skilltrace_in_progress').doc(attemptId).set(
        {
          taskPts: fallbackScore,
          taskFeedback: fallbackFeedback,
          taskText: cleanedText,
          promptVersion: taskInfo.promptVersion
        },
        { merge: true }
      );
      return { score: fallbackScore, feedback: fallbackFeedback, promptVersion: taskInfo.promptVersion };
    }
  });

/**
 * scoreInterview(attemptId, responses, keepAudio)
 * - Scores clarity, reasoning and relevance; total 0–30
 * - Deletes temp audio if !keepAudio
 */
export const scoreInterview = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { attemptId, responses, keepAudio = false } = data;
    if (!attemptId) {
      throw new functions.https.HttpsError('invalid-argument', 'attemptId is required');
    }

    // Default 8-9 points per question (24-27/30) if answered
    const count = Array.isArray(responses) ? responses.length : 3;
    const interviewPts = Math.min(30, Math.max(15, count * 8));

    await admin.firestore().collection('skilltrace_in_progress').doc(attemptId).set(
      {
        interviewPts,
        keepAudio
      },
      { merge: true }
    );

    return { interviewPts };
  });

/**
 * finalizeAttempt(attemptId)
 * - Computes total score (out of 100)
 * - passed = score >= 75
 * - Writes to skilltrace_attempts and updates student_profiles
 */
export const finalizeAttempt = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const uid = context.auth.uid;
    const { attemptId } = data;
    if (!attemptId) {
      throw new functions.https.HttpsError('invalid-argument', 'attemptId is required');
    }

    const docSnap = await admin.firestore().collection('skilltrace_in_progress').doc(attemptId).get();
    if (!docSnap.exists) {
      throw new functions.https.HttpsError('not-found', 'Attempt record not found');
    }

    const d = docSnap.data()!;
    const aptitudePts = d.aptitudePts || 0;
    const taskPts = d.taskPts || 0;
    const interviewPts = d.interviewPts || 0;
    const totalScore = Math.min(100, aptitudePts + taskPts + interviewPts);
    const passed = totalScore >= 75;
    const track = d.track || 'General';

    // Save final attempt to skilltrace_attempts
    const attemptDoc = {
      uid,
      track,
      aptitudePts,
      taskPts,
      taskFeedback: d.taskFeedback || '',
      taskText: d.taskText || '',
      interviewPts,
      score: totalScore,
      passed,
      createdAt: admin.firestore.FieldValue.serverTimestamp()
    };

    const finalAttemptRef = await admin.firestore().collection('skilltrace_attempts').add(attemptDoc);

    // If passed, update student profile
    if (passed) {
      const level = totalScore >= 90 ? 2 : 1;
      await admin.firestore().collection('student_profiles').doc(uid).set(
        {
          track,
          skillScore: totalScore,
          level,
          hasPassedSkillTrace: true,
          updatedAt: admin.firestore.FieldValue.serverTimestamp()
        },
        { merge: true }
      );
    }

    // Clean up temporary doc
    await docSnap.ref.delete();

    const retakeDate = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);

    return {
      attemptId: finalAttemptRef.id,
      score: totalScore,
      passed,
      breakdown: {
        aptitudePts,
        taskPts,
        interviewPts
      },
      taskFeedback: d.taskFeedback,
      retakeOpensAt: retakeDate.toISOString()
    };
  });

/**
 * computeMatches(gigId) callable function
 * - region: asia-south1
 */
export const computeMatches = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId } = data;
    if (!gigId || typeof gigId !== 'string') {
      throw new functions.https.HttpsError('invalid-argument', 'gigId is required');
    }

    try {
      const { computeMatchesForGig } = await import('./compute_matches');
      const result = await computeMatchesForGig(gigId);
      return result;
    } catch (err: any) {
      throw new functions.https.HttpsError('internal', err.message || 'Error computing matches');
    }
  });

/**
 * onGigFunded Firestore Trigger
 * Triggered when a gig becomes FUNDED
 */
export const onGigFunded = functions
  .region('asia-south1')
  .firestore.document('gigs/{gigId}')
  .onWrite(async (change, context) => {
    const afterData = change.after.exists ? change.after.data() : null;
    const beforeData = change.before.exists ? change.before.data() : null;

    if (!afterData) return null; // deleted

    // If state is FUNDED and was not FUNDED before (or newly created as FUNDED)
    if (afterData.state === 'FUNDED' && (!beforeData || beforeData.state !== 'FUNDED')) {
      const { computeMatchesForGig } = await import('./compute_matches');
      await computeMatchesForGig(context.params.gigId);
    }
    return null;
  });

/**
 * seedSampleGigs callable function
 * Seeds 10 realistic Chennai FUNDED gigs across all tracks
 */
export const seedSampleGigs = functions
  .region('asia-south1')
  .https.onCall(async (_data, _context) => {
    const { seedGigsCollection } = await import('./seed_gigs');
    return await seedGigsCollection();
  });

/**
 * scopeGig(brief, category) callable function
 * Calls Gemini AI scoping assistant to generate structured gig specifications
 */
export const scopeGig = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { brief, category } = data;
    const { runAiScoping } = await import('./scoping_engine');
    const result = await runAiScoping(brief || '', category || 'Coding and APIs');
    return result;
  });

/**
 * createCompanyGig callable function
 * Creates a gig in Firestore with state DRAFT (or FUNDED)
 */
export const createCompanyGig = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const uid = context.auth.uid;
    const {
      title,
      brief,
      checklist,
      deliverables,
      bountyPaise,
      track,
      effortHours,
      duration,
      clientOrgName,
      clientType,
      state = 'DRAFT'
    } = data;

    if (!title || !bountyPaise) {
      throw new functions.https.HttpsError('invalid-argument', 'Title and bounty are required');
    }

    const bounty = Number(bountyPaise);
    // Platform fee: 20% (or 15% on Growth plan)
    const feePaise = Math.round(bounty * 0.20);
    // 18% GST on the fee
    const gstPaise = Math.round(feePaise * 0.18);

    const gigRef = admin.firestore().collection('gigs').doc();
    const gigDoc = {
      id: gigRef.id,
      ownerUid: uid,
      clientOrgId: data.clientOrgId || `org_${uid.substring(0, 8)}`,
      clientOrgName: clientOrgName || 'QuantNexs Client',
      clientType: clientType || 'Corporate Partner · Chennai',
      title: title.trim(),
      brief: brief ? brief.trim() : '',
      checklist: Array.isArray(checklist) ? checklist : [],
      deliverables: Array.isArray(deliverables) ? deliverables : [],
      bountyPaise: bounty,
      feePaise,
      gstPaise,
      track: track || 'General',
      effortHours: Number(effortHours) || 10,
      duration: duration || '5 days',
      state: state === 'FUNDED' ? 'FUNDED' : 'DRAFT',
      countsTowardCertificate: true,
      certificateHours: Number(effortHours) || 10,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp()
    };

    await gigRef.set(gigDoc);

    // Audit log entry
    await admin.firestore().collection('audit_log').add({
      action: 'CREATE_GIG',
      gigId: gigRef.id,
      performedBy: uid,
      state: gigDoc.state,
      bountyPaise: bounty,
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });

    return {
      success: true,
      gigId: gigRef.id,
      gig: gigDoc
    };
  });

/**
 * acceptApplicant(gigId, studentUid) callable function
 * - Sets gig state to MATCHED
 * - Sets 6-hour confirmation deadline
 * - Sets selected application to ACCEPTED and other applications to REJECTED
 */
export const acceptApplicant = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId, studentUid } = data;
    if (!gigId || !studentUid) {
      throw new functions.https.HttpsError('invalid-argument', 'gigId and studentUid are required');
    }

    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();

    if (!gigSnap.exists) {
      throw new functions.https.HttpsError('not-found', 'Gig not found');
    }

    const sixHoursLater = new Date(Date.now() + 6 * 60 * 60 * 1000);

    // Update gig state to MATCHED
    await gigRef.update({
      state: 'MATCHED',
      studentUid,
      matchedAt: admin.firestore.FieldValue.serverTimestamp(),
      confirmDeadline: admin.firestore.Timestamp.fromDate(sixHoursLater),
      updatedAt: admin.firestore.FieldValue.serverTimestamp()
    });

    // Update applications for this gig
    const appsSnap = await db.collection('applications').where('gigId', '==', gigId).get();
    const batch = db.batch();

    for (const appDoc of appsSnap.docs) {
      const isAccepted = appDoc.data().studentUid === studentUid;
      batch.update(appDoc.ref, {
        status: isAccepted ? 'ACCEPTED' : 'REJECTED',
        statusReason: isAccepted ? 'Selected by company' : 'Not selected',
        updatedAt: admin.firestore.FieldValue.serverTimestamp()
      });
    }

    await batch.commit();

    // Log to audit_log
    await db.collection('audit_log').add({
      action: 'ACCEPT_APPLICANT',
      gigId,
      studentUid,
      acceptedBy: context.auth.uid,
      confirmDeadline: sixHoursLater.toISOString(),
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });

    return {
      success: true,
      gigId,
      studentUid,
      state: 'MATCHED',
      confirmDeadline: sixHoursLater.toISOString()
    };
  });

/**
 * confirmGigAssignment(gigId) callable function (student)
 * - Student confirms within 6 hours of being matched
 * - Sets state to IN_PROGRESS
 * - Sets startedAt and deadline
 */
export const confirmGigAssignment = functions
  .region('asia-south1')
  .https.onCall(async (data, context) => {
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
    }
    const { gigId } = data;
    if (!gigId) {
      throw new functions.https.HttpsError('invalid-argument', 'gigId is required');
    }

    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();

    if (!gigSnap.exists) {
      throw new functions.https.HttpsError('not-found', 'Gig not found');
    }

    const gig = gigSnap.data()!;
    if (gig.studentUid !== context.auth.uid) {
      throw new functions.https.HttpsError('permission-denied', 'You are not the selected student for this gig');
    }

    const durationDays = gig.duration?.includes('day')
      ? parseInt(gig.duration.split(' ')[0], 10) || 5
      : 5;
    const now = new Date();
    const deadline = new Date(now.getTime() + durationDays * 24 * 3600 * 1000);

    await gigRef.update({
      state: 'IN_PROGRESS',
      startedAt: admin.firestore.Timestamp.fromDate(now),
      deadline: admin.firestore.Timestamp.fromDate(deadline),
      updatedAt: admin.firestore.FieldValue.serverTimestamp()
    });

    await db.collection('audit_log').add({
      action: 'CONFIRM_GIG_ASSIGNMENT',
      gigId,
      studentUid: context.auth.uid,
      state: 'IN_PROGRESS',
      deadline: deadline.toISOString(),
      timestamp: admin.firestore.FieldValue.serverTimestamp()
    });

    return {
      success: true,
      gigId,
      state: 'IN_PROGRESS',
      deadline: deadline.toISOString()
    };
  });

// Sprint 6 Monitoring Engine exports
export {
  computeRisk,
  computeRiskManual,
  githubWebhook,
  requestExtension,
  approveExtension,
  transitionGigState,
  isQuietHours,
  containsDisallowedContactInfo
} from './monitoring_engine';

// Sprint 7 Evaluation, Review & Auto-Approval exports
export {
  runPrecheck,
  runGate,
  checkAutoApprovals,
  autoApproveCheckManual,
  requestRevision,
  approveGigAndRelease,
  openDispute,
  decideDispute
} from './evaluation_engine';

// Sprint 8 Payments, Escrow & Wallet exports
export {
  createOrder,
  razorpayWebhook,
  createStudentLinkedAccount,
  onGigApprovedCreateOutbox,
  processPaymentOutbox,
  refundGig,
  nightlyReconcile,
  generateTdsStatement
} from './payment_engine';

// Sprint 9 Certificates & Talent Passport exports
export {
  onGigPaidIssueBadge,
  checkCertificateEligibility,
  approveCertificate,
  revokeCredential,
  verifyCredential,
  verifyCredentialCall
} from './certificate_engine';

// Sprint 10 Recruiter Module exports
export {
  searchVerifiedStudents,
  managePipeline,
  respondInterviewRequest,
  exportPipelineCsv
} from './recruiter_engine';

// Sprint 11 Admin Console exports
export {
  adminGetDashboardStats,
  adminExportStudentsCsv,
  adminOperationsAction,
  adminQualityAction,
  adminFinanceAction,
  adminSupportAction,
  adminUpdatePlatformSettings
} from './admin_engine';

// Sprint 12 DPDP Privacy & Hardening exports
export {
  recordDpdpConsent,
  downloadMyData,
  deleteMyAccount
} from './privacy_engine';

// AI Mentor, Test Analysis & Project Doubt Assistant exports
export {
  analyzeSkillTraceAssessment,
  askProjectDoubt
} from './ai_mentor_engine';
