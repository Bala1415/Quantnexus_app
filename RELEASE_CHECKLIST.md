# TaskPulse · Google Play Store Release Checklist (Sprint 12)

## Pre-Release Organization & Legal
- [ ] Register Google Play Developer account as an **Organization** (QuantNexs Technologies) so 12-tester personal-account restriction does not apply.
- [ ] Publish Privacy Policy and Terms of Service at public HTTPS URLs (`quantnexustechnologies.com/privacy`, `quantnexustechnologies.com/terms`).
- [ ] Confirm Razorpay Route live marketplace approval and written fund-hold window before switching to live keys.

## 1. Security & Hardening
- [ ] Enable Firebase App Check (Play Integrity) for Firestore, Cloud Functions, and Cloud Storage.
- [ ] Verify rate-limiting (`enforceRateLimit`) on OTP, Gemini AI, and payment endpoints.
- [ ] Verify all Firestore & Storage security rules pass CI rules tests.
- [ ] Remove verbose debug logs and verify release obfuscation (`isMinifyEnabled = true`, `isShrinkResources = true` in `android/app/build.gradle.kts`).

## 2. Privacy (India DPDP Act)
- [ ] Consent screen timestamp recorded via `recordDpdpConsent`.
- [ ] Settings → **Download my data** (`downloadMyData` Cloud Function) verified end-to-end.
- [ ] Settings → **Delete my account** (`deleteMyAccount` Cloud Function) anonymizes PII while retaining statutory `ledger` rows.
- [ ] SkillTrace interview audio deleted after scoring by default.
- [ ] Privacy Policy & Terms links visible on Sign-In screen and Settings.

## 3. Reliability & Monitoring
- [ ] Firebase Crashlytics velocity alerts configured.
- [ ] Cloud Monitoring alerts configured for `razorpayWebhook` failures, `nightlyReconcile` mismatches, and Cloud Function 5xx error rates.
- [ ] Daily automated Firestore backups enabled in `asia-south1`.

## 4. Performance
- [ ] Cold app start verified < 2 s on mid-range Android device.
- [ ] Large lists paginated and images cached/compressed.

## 5. Accessibility
- [ ] TalkBack semantic labels verified on all icons, checkboxes, and action buttons.
- [ ] Text scaling tested up to 130% without layout clipping.
- [ ] Text contrast ≥ 4.5:1 verified across navy/teal/white surfaces.

## 6. Release Build & Store Listing
- [ ] Configure upload keystore (`android/key.properties`) and build signed AAB: `flutter build appbundle --flavor prod --release`.
- [ ] Enable Play App Signing in Google Play Console.
- [ ] Adaptive launcher icon generated from `assets/brand/quantnexs-logo.png` and teal (`#0A7C80`) splash screen configured.
- [ ] Upload screenshots (Home, SkillTrace, Projects, Sprint, Wallet, Passport), short description, and full description.

## 7. Play Console & Rollout
- [ ] Complete Data Safety form (phone, name, email, files, interview audio, financial info via Razorpay Route).
- [ ] Set Content Rating and Target Audience **18+**.
- [ ] Roll out to **Internal Testing** track → **Closed Testing** (pilot colleges) → **Production**.

## 8. Environment Flavors
- [ ] Switch `prod` flavor to production Firebase project (`taskpulse-prod`), Razorpay live keys, and Gemini production quotas.
