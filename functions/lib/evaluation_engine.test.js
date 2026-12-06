"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const node_test_1 = require("node:test");
const assert = require("node:assert");
const evaluation_engine_1 = require("./evaluation_engine");
(0, node_test_1.describe)('Sprint 7 Evaluation Engine', () => {
    (0, node_test_1.test)('Seeded good coding submission scores >= 70 and routes to SUBMITTED', () => {
        const result = (0, evaluation_engine_1.evaluateSubmissionPure)({
            track: 'coding',
            checklist: ['Implement Razorpay webhook', 'Write unit tests', 'Deploy PR'],
            evidence: [
                { itemIndex: 0, label: 'Implement Razorpay webhook', type: 'github', url: 'https://github.com/org/repo/pull/42', note: 'Webhook verified' },
                { itemIndex: 1, label: 'Write unit tests', type: 'github', url: 'https://github.com/org/repo/pull/42/checks', note: 'All 12 tests pass' },
                { itemIndex: 2, label: 'Deploy PR', type: 'link', url: 'https://staging.taskpulse.dev/demo', note: 'Live staging' }
            ],
            prUrl: 'https://github.com/org/repo/pull/42',
            liveUrl: 'https://staging.taskpulse.dev/demo',
            submissionText: 'Unique clean implementation of Razorpay signature verification with idempotency key.',
            previousSubmissionSnippets: ['Completely unrelated UI design portfolio figma components for ecommerce store']
        });
        assert.equal(result.stage1.hardFail, false);
        assert.ok(result.stage2.overallScore >= 70, `Expected score >= 70, got ${result.stage2.overallScore}`);
        assert.equal(result.route, 'SUBMITTED');
        assert.equal(result.flagToQualityStaff, false);
    });
    (0, node_test_1.test)('Plagiarised submission (> 30% similarity) is blocked as hard-fail', () => {
        const copiedText = 'const verifySignature = crypto.createHmac sha256 secret update payload digest hex compare signature';
        const result = (0, evaluation_engine_1.evaluateSubmissionPure)({
            track: 'coding',
            checklist: ['Implement webhook'],
            evidence: [
                { itemIndex: 0, label: 'Implement webhook', type: 'github', url: 'https://github.com/org/repo/pull/99', note: copiedText }
            ],
            prUrl: 'https://github.com/org/repo/pull/99',
            submissionText: copiedText,
            previousSubmissionSnippets: [copiedText]
        });
        assert.equal(result.stage1.hardFail, true);
        assert.ok(result.stage1.similarityPct > 30);
        assert.equal(result.route, 'blocked');
        assert.equal(result.flagToQualityStaff, true);
    });
    (0, node_test_1.test)('Submission containing an exposed API key is blocked (gitleaks hard-fail)', () => {
        const result = (0, evaluation_engine_1.evaluateSubmissionPure)({
            track: 'coding',
            checklist: ['Setup auth'],
            evidence: [
                { itemIndex: 0, label: 'Setup auth', type: 'github', url: 'https://github.com/org/repo/pull/10', note: 'key=AIzaSyDummyExposedSecretKey123456789012345' }
            ],
            prUrl: 'https://github.com/org/repo/pull/10'
        });
        assert.equal(result.stage1.secretFound, true);
        assert.equal(result.stage1.hardFail, true);
        assert.equal(result.route, 'blocked');
    });
    (0, node_test_1.test)('Stage 3 routing handles 50-69 fix_cycle and <50 blocked + quality flag', () => {
        const cleanStage1 = {
            category: 'coding',
            checks: [],
            secretFound: false,
            buildBroken: false,
            similarityPct: 0,
            hardFail: false,
            hardFailReasons: []
        };
        const fixCycle = (0, evaluation_engine_1.computeStage3Routing)(62, cleanStage1);
        assert.equal(fixCycle.route, 'fix_cycle');
        assert.equal(fixCycle.flagToQualityStaff, false);
        const lowScore = (0, evaluation_engine_1.computeStage3Routing)(42, cleanStage1);
        assert.equal(lowScore.route, 'blocked');
        assert.equal(lowScore.flagToQualityStaff, true);
    });
    (0, node_test_1.test)('48-hour auto-approval timer sends 24h & 44h reminders and auto-approves at 48h (emulator clock)', () => {
        const submittedAt = new Date('2026-11-24T10:00:00Z');
        const at12h = (0, evaluation_engine_1.computeAutoApproveStatus)(submittedAt, new Date('2026-11-24T22:00:00Z'), false);
        assert.equal(at12h.shouldAutoApprove, false);
        assert.equal(at12h.reminderTier, 'none');
        assert.equal(at12h.remainingHours, 36);
        const at25h = (0, evaluation_engine_1.computeAutoApproveStatus)(submittedAt, new Date('2026-11-25T11:00:00Z'), false);
        assert.equal(at25h.shouldAutoApprove, false);
        assert.equal(at25h.reminderTier, '24h');
        const at45h = (0, evaluation_engine_1.computeAutoApproveStatus)(submittedAt, new Date('2026-11-26T07:00:00Z'), false);
        assert.equal(at45h.shouldAutoApprove, false);
        assert.equal(at45h.reminderTier, '44h');
        const at48h = (0, evaluation_engine_1.computeAutoApproveStatus)(submittedAt, new Date('2026-11-26T10:00:00Z'), false);
        assert.equal(at48h.shouldAutoApprove, true);
        assert.equal(at48h.remainingHours, 0);
        // Dispute pauses the timer even after 48h
        const pausedAt72h = (0, evaluation_engine_1.computeAutoApproveStatus)(submittedAt, new Date('2026-11-27T10:00:00Z'), true);
        assert.equal(pausedAt72h.shouldAutoApprove, false);
    });
    (0, node_test_1.test)('Dispute payout splits calculate exact integer paise', () => {
        assert.deepEqual((0, evaluation_engine_1.computeDisputeSplitPaise)(300000, 'full_release'), {
            studentPaise: 300000,
            companyRefundPaise: 0,
            targetState: 'APPROVED'
        });
        assert.deepEqual((0, evaluation_engine_1.computeDisputeSplitPaise)(300000, '75_25'), {
            studentPaise: 225000,
            companyRefundPaise: 75000,
            targetState: 'PARTIAL_RELEASE'
        });
        assert.deepEqual((0, evaluation_engine_1.computeDisputeSplitPaise)(300000, '50_50'), {
            studentPaise: 150000,
            companyRefundPaise: 150000,
            targetState: 'PARTIAL_RELEASE'
        });
        assert.deepEqual((0, evaluation_engine_1.computeDisputeSplitPaise)(300000, 'refund'), {
            studentPaise: 0,
            companyRefundPaise: 300000,
            targetState: 'REFUNDED'
        });
    });
});
//# sourceMappingURL=evaluation_engine.test.js.map