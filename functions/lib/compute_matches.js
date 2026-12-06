"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.calculateStudentMatchScore = calculateStudentMatchScore;
exports.computeMatchesForGig = computeMatchesForGig;
const admin = require("firebase-admin");
/**
 * Calculates student match score for a gig using the PROJECT_CONTEXT.md formula:
 * MatchScore = 0.35 * skill + 0.25 * rating + 0.15 * onTime + 0.25 * availability
 * - Bayesian prior mean: 0.8 with weight 3
 * - Active gigs max: 2 (1 in exam weeks)
 * - One shortlist slot in five goes to the best student with < 2 completed gigs
 */
function calculateStudentMatchScore(studentProfile, gigData) {
    // 1. SkillTrace pass check
    if (!studentProfile.hasPassedSkillTrace) {
        return { isEligible: false, matchScore: 0, reasons: ['Has not cleared SkillTrace AI'] };
    }
    // 2. Active gigs limit check
    const activeGigCount = studentProfile.activeGigCount || 0;
    const examWeeks = Array.isArray(studentProfile.examWeeks) ? studentProfile.examWeeks : [];
    // Check if current date/week is in examWeeks (e.g. '2026-W47' or current month format)
    const today = new Date();
    const currentIsoWeek = `${today.getFullYear()}-W${Math.ceil((today.getDate() + 6) / 7)}`;
    const isExamWeek = examWeeks.some((w) => w === currentIsoWeek || w.includes(String(today.getMonth() + 1)));
    const maxActiveAllowed = isExamWeek ? 1 : 2;
    if (activeGigCount >= maxActiveAllowed) {
        return {
            isEligible: false,
            matchScore: 0,
            reasons: [
                isExamWeek
                    ? `Exam week active gig cap reached (${activeGigCount}/${maxActiveAllowed})`
                    : `Maximum active gigs reached (${activeGigCount}/${maxActiveAllowed})`
            ]
        };
    }
    // 3. Components
    // Skill: 0.0 - 1.0
    const rawSkill = (studentProfile.skillScore || 75) / 100.0;
    const gigTrack = (gigData.track || '').toLowerCase();
    const studentTrack = (studentProfile.track || '').toLowerCase();
    const isTrackMatch = gigTrack.length > 0 && (gigTrack === studentTrack || gigTrack.includes(studentTrack) || studentTrack.includes(gigTrack));
    const skill = isTrackMatch ? rawSkill : rawSkill * 0.85;
    // Rating: Bayesian prior mean 0.8 with weight 3
    const ratingCount = studentProfile.ratingCount || 0;
    const ratingAvgNorm = (studentProfile.ratingAvg || 4.0) / 5.0; // normalize 0-5 stars to 0-1
    const rating = ((ratingAvgNorm * ratingCount) + (0.8 * 3)) / (ratingCount + 3);
    // On-time rate: default 1.0 (100%)
    const onTime = studentProfile.onTimeRate !== undefined ? Number(studentProfile.onTimeRate) : 1.0;
    // Availability: freeHoursPerWeek vs effortHours
    const freeHours = studentProfile.freeHoursPerWeek || 15;
    const effortHours = gigData.effortHours || 10;
    const availability = Math.min(1.0, freeHours / effortHours);
    // Match score formula
    const matchScore = (0.35 * skill) + (0.25 * rating) + (0.15 * onTime) + (0.25 * availability);
    const roundedScore = Math.round(matchScore * 100) / 100;
    // Reasons list
    const reasons = [
        isTrackMatch ? `Direct track match (${gigData.track})` : `Cross-track candidate (${studentProfile.track || 'General'})`,
        `SkillTrace score: ${studentProfile.skillScore || 75}/100`,
        `Bayesian performance prior: ${Math.round(rating * 100)}%`,
        `Available capacity: ${freeHours}h/week for ${effortHours}h project`
    ];
    return {
        isEligible: true,
        matchScore: roundedScore,
        reasons
    };
}
/**
 * Computes matches for a gig:
 * - Scans eligible students who passed SkillTrace
 * - Applies eligibility filter & matching formula
 * - Reserving 1 in 5 shortlist slots for candidates with < 2 completed gigs
 * - Stores shortlist on gig document
 * - Sends FCM invitation to top 5
 */
async function computeMatchesForGig(gigId) {
    const db = admin.firestore();
    const gigRef = db.collection('gigs').doc(gigId);
    const gigSnap = await gigRef.get();
    if (!gigSnap.exists) {
        throw new Error(`Gig ${gigId} not found`);
    }
    const gigData = gigSnap.data();
    // Query students who have passed SkillTrace
    const profilesSnap = await db
        .collection('student_profiles')
        .where('hasPassedSkillTrace', '==', true)
        .get();
    const candidates = [];
    for (const doc of profilesSnap.docs) {
        const profile = doc.data();
        const { isEligible, matchScore, reasons } = calculateStudentMatchScore(profile, gigData);
        if (isEligible && matchScore > 0) {
            candidates.push({
                uid: doc.id,
                track: profile.track || 'General',
                skillScore: profile.skillScore || 75,
                completedGigsCount: profile.completedGigsCount || 0,
                matchScore,
                reasons
            });
        }
    }
    // Sort by match score descending
    candidates.sort((a, b) => b.matchScore - a.matchScore);
    // Apply shortlist selection:
    // "One shortlist slot in five goes to the best student with < 2 completed gigs"
    const shortlist = [];
    const freshCandidates = candidates.filter(c => c.completedGigsCount < 2);
    const experiencedCandidates = candidates.filter(c => c.completedGigsCount >= 2);
    let freshIdx = 0;
    let expIdx = 0;
    for (let slot = 0; slot < 5 && (freshIdx < freshCandidates.length || expIdx < experiencedCandidates.length); slot++) {
        // 5th slot (index 4) or 1-in-5 preference reserved for fresh student (< 2 completed gigs)
        if (slot % 5 === 4 && freshIdx < freshCandidates.length) {
            shortlist.push(freshCandidates[freshIdx++]);
        }
        else {
            // Pick best overall remaining
            if (expIdx < experiencedCandidates.length && freshIdx < freshCandidates.length) {
                if (experiencedCandidates[expIdx].matchScore >= freshCandidates[freshIdx].matchScore) {
                    shortlist.push(experiencedCandidates[expIdx++]);
                }
                else {
                    shortlist.push(freshCandidates[freshIdx++]);
                }
            }
            else if (expIdx < experiencedCandidates.length) {
                shortlist.push(experiencedCandidates[expIdx++]);
            }
            else if (freshIdx < freshCandidates.length) {
                shortlist.push(freshCandidates[freshIdx++]);
            }
        }
    }
    // Store match data and shortlist on gig
    await gigRef.set({
        matchedCandidates: shortlist,
        lastMatchedAt: admin.firestore.FieldValue.serverTimestamp()
    }, { merge: true });
    // Store subcollection records for candidates
    const candidatesCollection = gigRef.collection('candidates');
    for (const cand of shortlist) {
        await candidatesCollection.doc(cand.uid).set({
            ...cand,
            notifiedAt: admin.firestore.FieldValue.serverTimestamp()
        }, { merge: true });
    }
    // Send FCM notifications to top 5 candidates
    const fcmTokens = [];
    for (const cand of shortlist) {
        try {
            const userSnap = await db.collection('users').doc(cand.uid).get();
            const token = userSnap.data()?.fcmToken;
            if (token && typeof token === 'string') {
                fcmTokens.push(token);
            }
        }
        catch (_) {
            // ignore user fetch errors
        }
    }
    if (fcmTokens.length > 0) {
        try {
            await admin.messaging().sendEach(fcmTokens.map(token => ({
                token,
                notification: {
                    title: `New Matched Project: ${gigData.title}`,
                    body: `₹${(gigData.bountyPaise || 0) / 100} bounty · Matched to your skills! Review & apply now.`
                },
                data: {
                    gigId,
                    route: `/student/projects`
                }
            })));
        }
        catch (fcmErr) {
            console.warn('FCM dispatch note (ignored in emulator):', fcmErr);
        }
    }
    return {
        success: true,
        totalEligible: candidates.length,
        shortlist
    };
}
//# sourceMappingURL=compute_matches.js.map