# TaskPulse – Project Context

## Product
TaskPulse is a paid micro-internship mobile app by QuantNexs Technologies (Guduvanchery, Chennai; tagline "Intelligence for Everyday Impact"). Companies post short paid projects (3–7 days, 5–15 hours, ₹1,500–₹5,000). Students must first pass the SkillTrace AI assessment (score ≥ 75/100) before they can see or apply for projects. Company money is held in escrow by a licensed payment partner (Razorpay Route) before work starts. Every approved project gives the student a signed badge; 40 verified hours across at least 4 approved projects in one semester earns a TaskPulse Micro-Internship Certificate issued by QuantNexs Technologies.

## Platform
Flutter (Dart 3), Android first. Riverpod for state, go_router for navigation, Firebase (Auth phone OTP, Firestore, Cloud Functions in TypeScript, Storage, FCM, Crashlytics, Analytics). All Firebase resources in region asia-south1. AI calls (Gemini) and payment calls (Razorpay) happen only inside Cloud Functions. No secrets in the Flutter app.

## Brand
- Colours: navy #0E2F5A (text, primary dark), teal #0A7C80 (primary buttons, top bar, accents), teal-dark #075F62, lime #8DC63F (highlights), orange #F2A33A (accent line), light-blue #EAF4F8 (hero panels), light-green #EEF7EF, ground #F5F8FA, border #E1E6EE, muted text #4A5670, success #2E7D32, warning bg #FFF4DB / text #8A5A00, danger bg #FDE8E1 / text #A3360D.
- Fonts: Plus Jakarta Sans (headings, 800 weight), Inter (body). Use google_fonts.
- Logo: assets/brand/quantnexs-logo.png (QuantNexs Technologies wordmark). Product wordmark: "Task" in navy + "Pulse" in teal. SkillTrace wordmark: "Skill" navy + "Trace" teal + "AI" lime.
- Cards: white, 14 px radius, 1 px border #E1E6EE. Buttons: 12 px radius, min height 48, full width on mobile. Touch targets ≥ 44 px. Text contrast ≥ 4.5:1.

## App shell (every screen)
1. Top bar (teal, 48 px): phone icon + "+91 89256 61217" (tap to call) on the left; SIGN IN / SIGN OUT on the right.
2. Header (white, 70 px, 4 px teal bottom border): QuantNexs logo left (tap = home); role chip + hamburger icon right.
3. Hamburger opens a white panel with a 4 px teal top border over a dimmed background. Rows are uppercase, letter-spaced, with + / − to expand: PRODUCTS, PROJECTS, RESOURCES, FAQ, ABOUT; then CONTACT and SEARCH (with search field). No "Dashboards" entry.
4. Signed-in students, companies and recruiters get a bottom tab bar for their role. Admin staff do not.

## Roles
- student: SkillTrace gate → "How it works for you" guide → tabs Home, Projects, Sprint, Wallet, Passport.
- company (client): first sign-in shows "How it works for companies" → tabs Home, Post, Applicants, Review, Payments.
- recruiter: tabs Search, Verify, Pipeline.
- admin (QuantNexs staff): Admin Console with staff sub-roles super_admin, operations, quality, finance, certificates, support. Each sub-role sees its own screens plus a collapsible "Your playbook" card. Staff sub-role is a Firebase custom claim, never chosen by the user.

## Firestore data model (top-level collections)
users/{uid}: role, staffRole?, name, phone, email, collegeId?, gradYear?, dob, kycStatus, upiVerified, createdAt, seenStudentGuide, seenCompanyGuide
skilltrace_attempts/{id}: uid, track, answers, quizPts, taskText, taskPts, taskFeedback, interviewPts, score, passed, createdAt
student_profiles/{uid}: track, skillScore, level, ratingAvg, ratingCount, onTimeRate, activeGigCount, examWeeks[], freeHoursPerWeek
client_orgs/{id}: name, pan, gstin, plan, ownerUid, kybStatus
gig_templates/{id}: category, title, deliverables[], checks[], effortHours, priceMin, priceMax
gigs/{id}: clientOrgId, templateId, title, brief, checklist[], bountyPaise, feePaise, gstPaise, deadline, track, state, studentUid?, milestones[], createdAt
applications/{id}: gigId, studentUid, pitch, matchScore, reasons[], status
submissions/{id}: gigId, studentUid, evidence[], prUrl?, videoUrl?, gateScore, gateReport, route, createdAt
ledger/{id} (append-only): gigId, type (HOLD|RELEASE|FEE|REFUND|PAYOUT|TDS), amountPaise, paRef, idemKey, createdAt
payouts/{id}, webhook_events/{eventId}, disputes/{id}, credentials/{id}, verifications/{id}, risk_scores/{gigId}, checkins/{id}, tickets/{id}, audit_log/{id}
Money is always integer paise.

## Gig states
DRAFT → FUNDED → MATCHED → IN_PROGRESS → GATE_CHECK → SUBMITTED → (REVISION) → APPROVED → PAID; side paths DISPUTED → APPROVED | PARTIAL_RELEASE | REFUNDED; FUNDED → REFUNDED if unmatched 7 days. Only Cloud Functions change gig state, through one guarded transition function that also writes ledger entries and an audit_log row.

## Business rules
- SkillTrace AI: 4 steps (track, 3 aptitude questions, 1 skill task, 3 interview answers). Points: aptitude 40, task 30, interview 30. Pass ≥ 75. Retake after 7 days.
- Matching score = 0.35·skill + 0.25·rating (Bayesian prior mean 0.8, weight 3) + 0.15·on-time + 0.25·availability. One shortlist slot in five goes to the best student with < 2 completed gigs. Students hold max 2 active gigs (1 in exam weeks).
- Company pays bounty + platform fee (20% default, 15% on Growth plan) + 18% GST on the fee.
- Submit unlocks only when every checklist item has evidence and the pre-check has run. Gate score ≥ 70 goes to the company; 50–69 one fix cycle; < 50 or hard fail blocked.
- Company review: approve (release), one revision, or dispute. No response for 48 h = automatic approval. Dispute: 3 tiers; outcomes full release, 75/25, 50/50, refund.
- Certificate: 40 verified hours + ≥ 4 approved gigs in one semester, approved by a certificates staff member, signed with the QuantNexs key, verifiable by ID and QR. Never sold. Revocable on proven fraud.
- Students must be 18+ and enrolled in a college in India. Students never pay.

## Contact (used in Contact screen and FAQ)
info@quantnexustechnologies.com · +91 8925661217 · 044-46113187 · No 15 VV Iyer Street, Srinivasapuram, Guduvanchery, Chennai 603202

## Code conventions
lib/core (theme, router, widgets), lib/features/<feature>/{data,domain,presentation}, functions/src/<engine>. Null-safe Dart, no business logic in widgets, every Firestore read through a repository. Write widget tests for each screen and unit tests for every rule. Keep strings in one l10n file (English now; Tamil later).
