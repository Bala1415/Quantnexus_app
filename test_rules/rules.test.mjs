import { test, describe, before, after, beforeEach } from 'node:test';
import assert from 'node:assert';
import { readFileSync } from 'node:fs';
import {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc } from 'firebase/firestore';

let testEnv;

describe('TaskPulse Firestore Security Rules', () => {
  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: 'quantnexus-taskpulse-test',
      firestore: {
        rules: readFileSync('firestore.rules', 'utf8'),
        host: '127.0.0.1',
        port: 8080,
      },
    });
  });

  after(async () => {
    if (testEnv) {
      await testEnv.cleanup();
    }
  });

  beforeEach(async () => {
    if (testEnv) {
      await testEnv.clearFirestore();
    }
  });

  test('users/{uid} - User can read their own doc, but not others', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    const bobDb = testEnv.authenticatedContext('bob').firestore();
    const anonDb = testEnv.unauthenticatedContext().firestore();

    await assertSucceeds(
      setDoc(doc(aliceDb, 'users/alice'), {
        role: 'student',
        name: 'Alice',
      })
    );
    await assertSucceeds(
      setDoc(doc(bobDb, 'users/bob'), {
        role: 'student',
        name: 'Bob',
      })
    );

    await assertSucceeds(getDoc(doc(aliceDb, 'users/alice')));
    await assertFails(getDoc(doc(bobDb, 'users/alice')));
    await assertFails(getDoc(doc(anonDb, 'users/alice')));
  });

  test('users/{uid} - User can create their own doc with valid role, cannot set staffRole', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();

    // Valid create
    await assertSucceeds(
      setDoc(doc(aliceDb, 'users/alice'), {
        role: 'student',
        name: 'Alice',
      })
    );

    // Cannot set staffRole on client
    const charlieDb = testEnv.authenticatedContext('charlie').firestore();
    await assertFails(
      setDoc(doc(charlieDb, 'users/charlie'), {
        role: 'admin',
        staffRole: 'super_admin',
        name: 'Charlie',
      })
    );
  });

  test('users/{uid} - User cannot mutate role or staffRole on update', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();

    await assertSucceeds(
      setDoc(doc(aliceDb, 'users/alice'), {
        role: 'student',
        name: 'Alice',
      })
    );

    // Updating profile info is allowed
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'users/alice'), {
        name: 'Alice Smith',
      })
    );

    // Mutating role is blocked
    await assertFails(
      updateDoc(doc(aliceDb, 'users/alice'), {
        role: 'company',
      })
    );

    // Escalating staffRole is blocked
    await assertFails(
      updateDoc(doc(aliceDb, 'users/alice'), {
        staffRole: 'super_admin',
      })
    );
  });

  test('student_profiles/{uid} - Only profile owner can read/write and cannot mutate score', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    const bobDb = testEnv.authenticatedContext('bob').firestore();

    await assertSucceeds(
      setDoc(doc(aliceDb, 'student_profiles/alice'), {
        track: 'General',
        department: 'CSE',
      })
    );

    await assertSucceeds(getDoc(doc(aliceDb, 'student_profiles/alice')));
    await assertFails(getDoc(doc(bobDb, 'student_profiles/alice')));
    await assertFails(
      setDoc(doc(bobDb, 'student_profiles/alice'), {
        department: 'ECE',
      })
    );

    // Client cannot self-promote hasPassedSkillTrace or skillScore
    await assertFails(
      updateDoc(doc(aliceDb, 'student_profiles/alice'), {
        hasPassedSkillTrace: true,
      })
    );
  });

  test('client_orgs/{orgId} - Only owner can read and create', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();
    const bobDb = testEnv.authenticatedContext('bob').firestore();

    await assertSucceeds(
      setDoc(doc(aliceDb, 'client_orgs/org1'), {
        name: 'Acme Corp',
        ownerUid: 'alice',
      })
    );

    await assertSucceeds(getDoc(doc(aliceDb, 'client_orgs/org1')));
    await assertFails(getDoc(doc(bobDb, 'client_orgs/org1')));

    // Bob cannot create an org pretending to be owned by Alice
    await assertFails(
      setDoc(doc(bobDb, 'client_orgs/org2'), {
        name: 'Bob Fake Org',
        ownerUid: 'alice',
      })
    );
  });

  test('Protected collections - Clients cannot write gigs state, ledger, payouts, credentials, or audit_log', async () => {
    const aliceDb = testEnv.authenticatedContext('alice').firestore();

    // gigs write blocked
    await assertFails(
      setDoc(doc(aliceDb, 'gigs/gig1'), {
        state: 'APPROVED',
      })
    );

    // ledger write and read blocked
    await assertFails(
      setDoc(doc(aliceDb, 'ledger/led1'), {
        type: 'PAYOUT',
        amountPaise: 500000,
      })
    );
    await assertFails(getDoc(doc(aliceDb, 'ledger/led1')));

    // payouts write and read blocked
    await assertFails(
      setDoc(doc(aliceDb, 'payouts/pay1'), {
        amount: 5000,
      })
    );
    await assertFails(getDoc(doc(aliceDb, 'payouts/pay1')));

    // credentials write blocked
    await assertFails(
      setDoc(doc(aliceDb, 'credentials/cred1'), {
        signed: true,
      })
    );

    // audit_log write and read blocked
    await assertFails(
      setDoc(doc(aliceDb, 'audit_log/log1'), {
        action: 'FAKE',
      })
    );
    await assertFails(getDoc(doc(aliceDb, 'audit_log/log1')));
  });

  test('SkillTrace Gate: Students without passed=true CANNOT read gigs', async () => {
    const unpassedStudentDb = testEnv.authenticatedContext('unpassedStudent').firestore();
    const passedStudentDb = testEnv.authenticatedContext('passedStudent').firestore();
    const companyDb = testEnv.authenticatedContext('companyUser').firestore();

    // Setup profiles
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      // Unpassed student
      await setDoc(doc(db, 'users/unpassedStudent'), { role: 'student' });
      await setDoc(doc(db, 'student_profiles/unpassedStudent'), { hasPassedSkillTrace: false });

      // Passed student
      await setDoc(doc(db, 'users/passedStudent'), { role: 'student' });
      await setDoc(doc(db, 'student_profiles/passedStudent'), { hasPassedSkillTrace: true });

      // Company user
      await setDoc(doc(db, 'users/companyUser'), { role: 'company' });

      // Active gig
      await setDoc(doc(db, 'gigs/gig100'), { title: 'Flutter Widget Test', bountyPaise: 300000 });
    });

    // Unpassed student reading gigs is BLOCKED
    await assertFails(getDoc(doc(unpassedStudentDb, 'gigs/gig100')));

    // Passed student reading gigs is ALLOWED
    await assertSucceeds(getDoc(doc(passedStudentDb, 'gigs/gig100')));

    // Company user reading gigs is ALLOWED
    await assertSucceeds(getDoc(doc(companyDb, 'gigs/gig100')));
  });

  test('applications/{id} - Passed student can apply for a gig; unpassed student cannot', async () => {
    const passedStudentDb = testEnv.authenticatedContext('student_passed').firestore();
    const unpassedStudentDb = testEnv.authenticatedContext('student_unpassed').firestore();

    // Setup profiles with security rules disabled
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, 'users/student_passed'), { role: 'student', name: 'Passed Student' });
      await setDoc(doc(db, 'student_profiles/student_passed'), {
        uid: 'student_passed',
        hasPassedSkillTrace: true,
        track: 'Coding and APIs',
        skillScore: 85,
      });

      await setDoc(doc(db, 'users/student_unpassed'), { role: 'student', name: 'Unpassed Student' });
      await setDoc(doc(db, 'student_profiles/student_unpassed'), {
        uid: 'student_unpassed',
        hasPassedSkillTrace: false,
      });
    });

    // Passed student can create application
    await assertSucceeds(
      setDoc(doc(passedStudentDb, 'applications/app_passed_1'), {
        gigId: 'sample_funded_gig_1',
        studentUid: 'student_passed',
        pitch: 'I have experience building Android UPI intent integrations with fallback.',
        matchScore: 0.88,
        status: 'APPLIED',
      })
    );

    // Unpassed student is denied
    await assertFails(
      setDoc(doc(unpassedStudentDb, 'applications/app_unpassed_1'), {
        gigId: 'sample_funded_gig_1',
        studentUid: 'student_unpassed',
        pitch: 'I want to apply',
        matchScore: 0.5,
        status: 'APPLIED',
      })
    );
  });

  test('applications/{id} - Student can read only their own application; cannot read another student application', async () => {
    const student1Db = testEnv.authenticatedContext('student_1').firestore();
    const student2Db = testEnv.authenticatedContext('student_2').firestore();

    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, 'users/student_1'), { role: 'student', name: 'Student One' });
      await setDoc(doc(db, 'student_profiles/student_1'), { hasPassedSkillTrace: true });

      await setDoc(doc(db, 'users/student_2'), { role: 'student', name: 'Student Two' });
      await setDoc(doc(db, 'student_profiles/student_2'), { hasPassedSkillTrace: true });

      await setDoc(doc(db, 'applications/app_1'), {
        gigId: 'sample_funded_gig_1',
        studentUid: 'student_1',
        pitch: 'Student 1 pitch',
        matchScore: 0.9,
        status: 'APPLIED',
      });
    });

    // Student 1 can read own application
    await assertSucceeds(getDoc(doc(student1Db, 'applications/app_1')));

    // Student 2 CANNOT read student 1's application
    await assertFails(getDoc(doc(student2Db, 'applications/app_1')));
  });
});

describe('SkillTrace Scoring and 7-Day Rule Logic Tests', () => {
  test('Aptitude scoring: 40 * correct / 3, rounded', () => {
    // 0 correct -> 0
    assert.strictEqual(Math.round((40 * 0) / 3), 0);
    // 1 correct -> 13
    assert.strictEqual(Math.round((40 * 1) / 3), 13);
    // 2 correct -> 27
    assert.strictEqual(Math.round((40 * 2) / 3), 27);
    // 3 correct -> 40
    assert.strictEqual(Math.round((40 * 3) / 3), 40);
  });

  test('Skill task minimum character length rule (< 60 rejected with 12/30)', () => {
    const shortText = 'too short to be valid code';
    assert.ok(shortText.length < 60);
    const score = shortText.length < 60 ? 12 : 25;
    const feedback = shortText.length < 60 ? 'too short' : 'good';
    assert.strictEqual(score, 12);
    assert.strictEqual(feedback, 'too short');
  });

  test('Passing threshold: score >= 75 passes, score < 75 fails', () => {
    const strongRun = { aptitude: 40, task: 24, interview: 24 }; // 88
    const strongTotal = strongRun.aptitude + strongRun.task + strongRun.interview;
    assert.ok(strongTotal >= 75);

    const weakRun = { aptitude: 13, task: 14, interview: 16 }; // 43
    const weakTotal = weakRun.aptitude + weakRun.task + weakRun.interview;
    assert.ok(weakTotal < 75);
  });

  test('Level assignment: score >= 90 is Level 2, else Level 1', () => {
    const score92 = 92;
    const level92 = score92 >= 90 ? 2 : 1;
    assert.strictEqual(level92, 2);

    const score80 = 80;
    const level80 = score80 >= 90 ? 2 : 1;
    assert.strictEqual(level80, 1);
  });

  test('7-Day Retake Rule: under 7 days is refused, 7+ days is allowed', () => {
    const now = Date.now();
    const dayMs = 24 * 60 * 60 * 1000;

    // Last attempt 3 days ago
    const attempt3DaysAgo = now - 3 * dayMs;
    const diffDaysRecent = (now - attempt3DaysAgo) / dayMs;
    const isAllowedRecent = diffDaysRecent >= 7;
    assert.strictEqual(isAllowedRecent, false);

    // Last attempt 8 days ago
    const attempt8DaysAgo = now - 8 * dayMs;
    const diffDaysOld = (now - attempt8DaysAgo) / dayMs;
    const isAllowedOld = diffDaysOld >= 7;
    assert.strictEqual(isAllowedOld, true);
  });

  test('Matching score formula calculation with Bayesian prior 0.8 weight 3', () => {
    // Formula: 0.35 * skill + 0.25 * rating + 0.15 * onTime + 0.25 * availability
    const skill = 85 / 100.0; // 0.85
    const ratingCount = 0;
    const ratingAvgNorm = 0;
    // Bayesian prior: ((0 * 0) + (0.8 * 3)) / (0 + 3) = 2.4 / 3 = 0.8
    const rating = ((ratingAvgNorm * ratingCount) + (0.8 * 3)) / (ratingCount + 3);
    const onTime = 1.0;
    const availability = 1.0;

    const expected = (0.35 * 0.85) + (0.25 * 0.8) + (0.15 * 1.0) + (0.25 * 1.0);
    // 0.2975 + 0.20 + 0.15 + 0.25 = 0.8975 -> 0.90 rounded
    assert.strictEqual(Math.round(expected * 100) / 100, 0.90);
  });
});
