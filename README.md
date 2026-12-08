# TaskPulse — QuantNexs Micro-Internship Platform

TaskPulse is a mobile-first micro-internship marketplace built by **QuantNexs Technologies** (Chennai, India). It connects SkillTrace-verified college students with companies and recruiters through escrow-backed short projects, real-time sprint monitoring, AI quality gates, Ed25519-signed credentials, and a role-based Admin Console.

---

## Portals & Flows

1. **Student Portal** (`/student/*`, `/skilltrace`):
   - **Onboarding & Assessment**: First-time student signup flows directly into **SkillTrace AI** (10 real-world domains, Aptitude MCQs + AI-analyzed Verbal/Skill Task). Returning students log straight into `/student/home` and can retake/upgrade from **Passport**.
   - **Free vs. Premium Paths**:
     - *Free*: Aptitude + Verbal/Skill evaluation → unlocks **Matched Projects** (`/student/projects`).
     - *Premium*: Unlocks **Aria AI Avatar Interview** in SkillTrace and the **24×7 AI Project Doubt Assistant** inside `/student/sprint`.
   - **Sprint Workspace** (`/student/sprint`): Deliverables checklist (evidence-gated), daily check-ins, in-app chat with phone/UPI blocking, exam mode calendar, AI pre-check, and submission with 48-hour auto-approval protection.
   - **Wallet & Passport** (`/student/wallet`, `/student/passport`): Escrow tracking, UPI/PAN verification, TDS PDF statements, 40-hour/4-project certificate progress, LinkedIn sharing, QR/PDF certificates, and India DPDP data export/deletion.
2. **Company Portal** (`/company/*`):
   - AI-assisted 4-step **Post a Project** wizard (Razorpay Route escrow checkout + dev fallback), ranked **Applicants** shortlist, **Submission Review** (Quality Report, 48h auto-approve countdown, 1-click approve & rate, revision, or dispute), and **Payments** (KPIs + GST Invoice PDFs).
3. **Recruiter Portal** (`/recruiter/*`):
   - **Talent Search** across verified students (track/hours/rating/city filters, privacy-safe), **Post Project** to student feed, **Hiring Pipeline** (Shortlist → Interview Request → Offer → Hired conversion tracking + CSV export), and **Verify** (ID & QR scanner).
4. **QuantNexs Admin Console** (`/admin`):
   - 6 custom-claim sub-roles (`super_admin`, `operations`, `quality`, `finance`, `certificates`, `support`) with playbooks, live **Company ↔ Student Project Sync**, **Pending Admin Approval / Rejection & Add Admin**, student directory CSV export, risk board, dispute resolution, and credential issuance/revocation.

---

## Prerequisites

- **Flutter SDK** (Dart `>=3.2.0 <4.0.0`)
- **Android Studio / Android SDK** + **ADB** (with USB Debugging enabled on a physical Android device or emulator)
- **Node.js `>= 18`** & `npm` (for Cloud Functions in `functions/`)
- **Firebase Project** (Auth with Google & Email/Password enabled, Cloud Firestore in `asia-south1`, and optionally Blaze plan for Cloud Functions)

---

## Project Setup

### 1. Clone & Install Dependencies
```powershell
git clone <your-repo-url>
cd Quantnexus
flutter pub get
```

### 2. Configure Environment Secrets
Copy `.env.example` to `.env` (project root) and `functions/.env`:
```powershell
Copy-Item .env.example .env
Copy-Item .env.example functions/.env
```
Open both files and set your Gemini API key:
```env
GEMINI_API_KEY=your_actual_gemini_api_key
```
> **Security**: `.env`, `functions/.env`, `serviceAccountKey.json`, `*.jks`, and `key.properties` are ignored in `.gitignore`. Never commit API keys to Git.

### 3. Firebase Setup
1. Place your Android `google-services.json` in `android/app/google-services.json` (configured for `com.example.quantnexus` on the `dev` flavour).
2. In **Firebase Console → Authentication → Sign-in method**, enable **Google** and **Email/Password**.
   - For Google Sign-In on Android debug builds, add your debug SHA-1 fingerprint (`keytool -list -v -keystore ~/.android/debug.keystore`) in Firebase Project Settings.
3. In **Firebase Console → Firestore Database → Rules**, paste the contents of `firestore.rules` and click **Publish**.

---

## Running the App on Android

Connect your Android device via USB (verify with `adb devices`), then run:

```powershell
# Run with Gemini AI enabled
flutter run --flavor dev -d <DEVICE_ID> --dart-define=GEMINI_API_KEY=your_gemini_api_key

# Example for connected device RZCY521EGDL:
flutter run --flavor dev -d RZCY521EGDL --dart-define=GEMINI_API_KEY=your_gemini_api_key
```

*(Note: `--flavor dev` is required because `dev` and `prod` product flavours are configured in `android/app/build.gradle.kts`.)*

### Building a Sharable Release APK
```powershell
flutter build apk --flavor dev --release --no-shrink --dart-define=GEMINI_API_KEY=your_gemini_api_key
```
Output APK: `build/app/outputs/flutter-apk/app-dev-release.apk`

---

## Cloud Functions Setup (Optional — Requires Firebase Blaze Plan)

```powershell
cd functions
npm install
npm run build
```

Deploy rules and functions (when logged into `firebase-tools`):
```powershell
firebase deploy --only firestore:rules,functions
```

> When running on the **Firebase Spark (free) plan**, the Flutter client automatically falls back to direct Firestore reads/writes (per `firestore.rules`) and optional `--dart-define=GEMINI_API_KEY` REST calls so all 4 portals can be demoed in real time without deploying Cloud Functions.

---

## Default Admin Login (Demo / Dev)

- **Email**: `admin@quantnexus.com`
- **Password**: `quantnexus`

> In **Firebase Console → Authentication → Users**, ensure `admin@quantnexus.com` has password `quantnexus` (or delete any old test entry so first sign-in registers it cleanly). Signing in opens `/admin` as `super_admin`, where you can approve/reject pending staff requests or invite other admins.

---

## Running Tests & Static Analysis

```powershell
# Flutter static analysis
flutter analyze lib/

# Flutter unit & widget tests
flutter test

# Cloud Functions TypeScript build & engine unit tests
cd functions
npm run build
npx ts-node src/monitoring_engine.test.ts
npx ts-node src/evaluation_engine.test.ts
```

---

## Repository Structure

```text
lib/
  core/
    models/          # AppUser, GigModel, ApplicationModel
    services/        # Auth, User, Gig, SkillTrace, AI Mentor, Company, Payment, Credential, Recruiter, Admin, Privacy
    widgets/         # Unified AppShell, RoleBottomBar, Search
    theme.dart       # Brand colors & typography
  features/
    login/           # Google & Email/Password sign-in
    onboarding/      # Role selection, Student/Company/Recruiter forms, Staff Pending
    skilltrace/      # 10-domain SkillTrace AI assessment, Free vs Premium gate, Aria Avatar Interview
    student/         # Home, Projects, Sprint Workspace (+ AI Doubt Assistant), Wallet, Passport
    company/         # Home, 4-step Post Wizard, Applicants, Review & Rating, Payments
    recruiter/       # Talent Search, Post Project, Pipeline, Verify
    admin/           # 6-role QuantNexs Admin Console & Staff Approval
    verify/          # Public Credential ID & QR Scanner verification
functions/src/       # TypeScript Cloud Functions (SkillTrace, Matching, Monitoring, Evaluation, Razorpay, Certificates, Recruiter, Admin, Privacy, AI Mentor)
firestore.rules      # Portal & role-based Firestore security rules
RELEASE_CHECKLIST.md # Play Store hardening & release checklist
```
