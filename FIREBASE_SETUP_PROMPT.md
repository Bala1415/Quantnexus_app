# Firebase Console Setup Instructions

## Step 1: Go to Firebase Project Dashboard
Open: https://console.firebase.google.com/project/taskpulse-dev-5db73/overview

---

## Step 2: Add Android App (REQUIRED BEFORE CONFIG)

**Navigate to:** Project Overview → **Android apps** tab (left sidebar)

**Paste these exactly when prompted:**

```
Package name: com.example.quantnexus
Website app links: (leave blank for now)
```

**Copy the generated Firebase config after adding app.**

---

## Step 3: Enable Authentication

**Navigate to:** Authentication → **Get started**

1. Click **"Email/Password"** to enable Email/Password sign-in
2. Scroll down and click **"Google/Google Sign-in"** to enable Google Sign-in
3. Click **"Done"** to save changes

---

## Step 4: Configure Cloud Functions for Gemini AI Scoping

**Navigate to:** Cloud Functions → **Overview**

**You should see these functions created:**
- `seedSampleGigs` - Sees Gig service
- `computeMatches` - Uses Gemini API for skill trace scoring
- `scopeGig` - Uses Gemini API for task scoping (requires GEMINI_API_KEY)

**Add Environment Variable for Gemini API Key:**
1. Click **"Create"** next to any function you want to update
2. Select `scopeGig` (or create new if missing)
3. Scroll to **"Variables"** section
4. Add variable: `GEMINI_API_KEY`
   - Value: [Your actual Gemini API key from google.aistudio.com]
5. Click **"Create function"**

**Region must be:** `asia-south1` (Mumbai)

---

## Step 5: Copy Firebase API Key

**Navigate to:** Project Settings ⚙️ → **General** tab

1. Scroll down to your **Android app** entry
2. Copy the **API key** shown
3. This is needed for Firebase Core initialization in Flutter

For local Functions emulator use, create `functions/.env` (do not commit it):
```bash
GEMINI_API_KEY="your-gemini-api-key-here"
```

Configure `GEMINI_API_KEY` in the deployed Functions environment using your
approved secret-management process. Do not put the key in source code or commit
any `.env` file.

---

## Step 6: Update Firebase Configuration in Code

**File:** `lib/firebase_options.dart`

**You need to replace these fake values with real ones from Firebase Console:**

```dart
static const FirebaseOptions android = FirebaseOptions(
  apiKey: 'YOUR_REAL_FIREBASE_API_KEY_HERE',  // ← Paste here
  appId: '<your-android-app-id-here>',        // ← e.g., 1:123456789012:android:abc12345
  messagingSenderId: 'YOUR_MESSAGING_SENDER_ID_FROM_CONSOLE',  // ← from Android app section
  projectId: 'taskpulse-dev-5db73',            // ✅ Already correct
  storageBucket: 'taskpulse-dev-5db73.appspot.com',
);
```

---

## Step 7: Verify Firebase Authentication Setup

**Navigate to:** Authentication → **Sign-in method** tab

You should see:
- [✓] Email/Password (green checkmark)
- [ ] Phone (may need manual enable in next step)
- [ ] Google (needs enabling)

**If Email/Password is not shown:**
1. Go to Authentication providers section on left sidebar
2. Click **"Email/Password"**
3. Enable "Enable Email/Password"
4. Save

---

## Step 8: Test Firebase Config in Flutter App

**Run:**
```bash
flutter pub get
flutter run -d RZCY521EGDL
```

Expected behavior: SMS OTP should no longer fail with `API key not valid`.
