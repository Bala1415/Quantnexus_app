"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const node_test_1 = require("node:test");
const assert = require("node:assert");
const monitoring_engine_1 = require("./monitoring_engine");
(0, node_test_1.describe)('Sprint 6 Monitoring & Chat Safety Engine', () => {
    (0, node_test_1.describe)('In-App Chat Content Guardian', () => {
        (0, node_test_1.test)('blocks standard 10-digit Indian phone numbers', () => {
            const res = (0, monitoring_engine_1.containsDisallowedContactInfo)('Call me at 9876543210 for project details');
            assert.strictEqual(res.disallowed, true);
        });
        (0, node_test_1.test)('blocks phone numbers with +91 country code', () => {
            const res = (0, monitoring_engine_1.containsDisallowedContactInfo)('Reach out on +919876543210');
            assert.strictEqual(res.disallowed, true);
        });
        (0, node_test_1.test)('blocks spaced or dashed phone numbers (anti-circumvention)', () => {
            const res1 = (0, monitoring_engine_1.containsDisallowedContactInfo)('Ping me 9 8 7 6 5 4 3 2 1 0');
            assert.strictEqual(res1.disallowed, true);
            const res2 = (0, monitoring_engine_1.containsDisallowedContactInfo)('My WhatsApp is 98765-43210');
            assert.strictEqual(res2.disallowed, true);
        });
        (0, node_test_1.test)('blocks UPI IDs (e.g. @okaxis, @okhdfcbank, @upi, @paytm)', () => {
            const res1 = (0, monitoring_engine_1.containsDisallowedContactInfo)('Send advance to anand@okaxis');
            assert.strictEqual(res1.disallowed, true);
            const res2 = (0, monitoring_engine_1.containsDisallowedContactInfo)('My UPI is student123@okhdfcbank');
            assert.strictEqual(res2.disallowed, true);
            const res3 = (0, monitoring_engine_1.containsDisallowedContactInfo)('Pay to freelance@paytm');
            assert.strictEqual(res3.disallowed, true);
        });
        (0, node_test_1.test)('blocks direct email addresses', () => {
            const res = (0, monitoring_engine_1.containsDisallowedContactInfo)('Send it to client@gmail.com');
            assert.strictEqual(res.disallowed, true);
        });
        (0, node_test_1.test)('allows legitimate project and technical discussions', () => {
            const res1 = (0, monitoring_engine_1.containsDisallowedContactInfo)('I have pushed the repository commit and configured the UPI intent fallback handler.');
            assert.strictEqual(res1.disallowed, false);
            const res2 = (0, monitoring_engine_1.containsDisallowedContactInfo)('Can you review the pull request PR #4? It contains the responsive header.');
            assert.strictEqual(res2.disallowed, false);
        });
    });
    (0, node_test_1.describe)('Quiet Hours Enforcement (10 PM to 7 AM IST)', () => {
        (0, node_test_1.test)('identifies 10:00 PM IST (16:30 UTC) as quiet hours', () => {
            const date = new Date('2026-11-22T16:30:00Z'); // 22:00 IST
            assert.strictEqual((0, monitoring_engine_1.isQuietHours)(date), true);
        });
        (0, node_test_1.test)('identifies 11:45 PM IST (18:15 UTC) as quiet hours', () => {
            const date = new Date('2026-11-22T18:15:00Z'); // 23:45 IST
            assert.strictEqual((0, monitoring_engine_1.isQuietHours)(date), true);
        });
        (0, node_test_1.test)('identifies 2:00 AM IST (20:30 UTC prev day) as quiet hours', () => {
            const date = new Date('2026-11-21T20:30:00Z'); // 02:00 IST
            assert.strictEqual((0, monitoring_engine_1.isQuietHours)(date), true);
        });
        (0, node_test_1.test)('identifies 6:59 AM IST (01:29 UTC) as quiet hours', () => {
            const date = new Date('2026-11-22T01:29:00Z'); // 06:59 IST
            assert.strictEqual((0, monitoring_engine_1.isQuietHours)(date), true);
        });
        (0, node_test_1.test)('identifies 7:00 AM IST (01:30 UTC) as waking hours (outside quiet hours)', () => {
            const date = new Date('2026-11-22T01:30:00Z'); // 07:00 IST
            assert.strictEqual((0, monitoring_engine_1.isQuietHours)(date), false);
        });
        (0, node_test_1.test)('identifies 12:00 PM IST (06:30 UTC) as waking hours (outside quiet hours)', () => {
            const date = new Date('2026-11-22T06:30:00Z'); // 12:00 IST
            assert.strictEqual((0, monitoring_engine_1.isQuietHours)(date), false);
        });
        (0, node_test_1.test)('identifies 9:30 PM IST (16:00 UTC) as waking hours (outside quiet hours)', () => {
            const date = new Date('2026-11-22T16:00:00Z'); // 21:30 IST
            assert.strictEqual((0, monitoring_engine_1.isQuietHours)(date), false);
        });
    });
    (0, node_test_1.describe)('Risk Calculation Progression with Emulator/Simulated Clock', () => {
        // Pure calculation logic simulation
        function calculatePureRisk({ totalDurationMs, elapsedMs, completedItems, totalItems, hoursSinceActivity, hasCheckin, unansweredClientHours = 0 }) {
            const progressRatio = completedItems / totalItems;
            const elapsedRatio = Math.min(1.5, elapsedMs / totalDurationMs);
            let risk = 0.05;
            if (elapsedRatio > progressRatio) {
                risk += (elapsedRatio - progressRatio) * 0.35;
            }
            if (!hasCheckin) {
                risk += 0.10;
            }
            if (hoursSinceActivity > 24) {
                risk += Math.min(0.25, ((hoursSinceActivity - 24) / 48) * 0.15 + 0.10);
            }
            if (unansweredClientHours > 24) {
                risk += 0.15;
            }
            const isPastDeadline = elapsedMs > totalDurationMs;
            const hoursOverdue = isPastDeadline ? (elapsedMs - totalDurationMs) / (1000 * 3600) : 0;
            if (hoursOverdue >= 24 && completedItems < totalItems) {
                risk = 0.95;
            }
            risk = Math.max(0.05, Math.min(1.0, Math.round(risk * 100) / 100));
            let band;
            if (risk >= 0.8 || hoursOverdue >= 24) {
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
            return { risk, band };
        }
        (0, node_test_1.test)('Fresh gig on schedule with check-in is green (< 0.3)', () => {
            const res = calculatePureRisk({
                totalDurationMs: 5 * 24 * 3600 * 1000,
                elapsedMs: 12 * 3600 * 1000, // 12 hours into 5-day gig
                completedItems: 1,
                totalItems: 3,
                hoursSinceActivity: 4,
                hasCheckin: true
            });
            assert.strictEqual(res.band, 'green');
            assert.ok(res.risk < 0.3);
        });
        (0, node_test_1.test)('Gig after 36 hours with no activity and lag turns amber (0.3 - 0.6)', () => {
            const res = calculatePureRisk({
                totalDurationMs: 5 * 24 * 3600 * 1000,
                elapsedMs: 36 * 3600 * 1000, // 36 hours in
                completedItems: 0,
                totalItems: 3,
                hoursSinceActivity: 36, // > 24h inactive
                hasCheckin: false
            });
            assert.strictEqual(res.band, 'amber');
            assert.ok(res.risk >= 0.3 && res.risk < 0.6);
        });
        (0, node_test_1.test)('Gig after 72 hours with sustained inactivity and unanswered message turns red (0.6 - 0.8)', () => {
            const res = calculatePureRisk({
                totalDurationMs: 5 * 24 * 3600 * 1000,
                elapsedMs: 72 * 3600 * 1000, // 3 days into 5-day gig
                completedItems: 0,
                totalItems: 3,
                hoursSinceActivity: 60,
                hasCheckin: false,
                unansweredClientHours: 28
            });
            assert.strictEqual(res.band, 'red');
            assert.ok(res.risk >= 0.6 && res.risk < 0.8);
        });
        (0, node_test_1.test)('Gig 24h past deadline with incomplete work triggers reassignment (> 0.8)', () => {
            const res = calculatePureRisk({
                totalDurationMs: 5 * 24 * 3600 * 1000,
                elapsedMs: 6 * 24 * 3600 * 1000, // 24h past 5-day deadline
                completedItems: 1,
                totalItems: 3,
                hoursSinceActivity: 48,
                hasCheckin: false
            });
            assert.strictEqual(res.band, 'reassign');
            assert.ok(res.risk >= 0.8);
        });
    });
});
//# sourceMappingURL=monitoring_engine.test.js.map