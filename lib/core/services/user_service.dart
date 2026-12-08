import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import 'auth_service.dart';

/// Local session state so passing SkillTrace unlocks Projects immediately
/// even if Firestore rules/indexes are still propagating.
final localPassedSkillTraceProvider = StateProvider<Map<String, dynamic>?>((ref) => null);
final localStudentPremiumProvider = StateProvider<bool>((ref) => false);

final userProfileProvider = StreamProvider<AppUser?>((ref) {
  final authState = ref.watch(authStateProvider);
  final localPass = ref.watch(localPassedSkillTraceProvider);
  final localPremium = ref.watch(localStudentPremiumProvider);
  final user = authState.value;
  if (user == null) {
    return Stream.value(null);
  }

  final firestore = FirebaseFirestore.instance;

  // Stream user document
  return firestore.collection('users').doc(user.uid).snapshots().asyncMap((doc) async {
    final authService = ref.read(authServiceProvider);
    final staffRoleClaim = await authService.getStaffRoleClaim();

    final data = doc.data();
    final emailLower = user.email?.toLowerCase();
    final isPresetAdmin = emailLower == 'admin@quantnexus.com' || emailLower == 'admin@quantnexs.com';

    String? resolvedStaffRole = staffRoleClaim ?? (data?['staffRole'] as String?);
    if (resolvedStaffRole == null && emailLower != null && emailLower.isNotEmpty) {
      try {
        final inviteSnap = await firestore.collection('staff_invites').doc(emailLower).get();
        if (inviteSnap.exists && inviteSnap.data()?['status'] != 'REVOKED') {
          resolvedStaffRole = inviteSnap.data()?['staffRole'] as String?;
        }
      } catch (_) {}
    }

    final effectiveData = isPresetAdmin
        ? <String, dynamic>{
            'role': 'admin',
            'name': 'QuantNexs Admin',
            'email': user.email,
            ...?data,
          }
        : (resolvedStaffRole != null
            ? <String, dynamic>{
                ...?data,
                'role': 'admin',
                'staffRole': resolvedStaffRole,
              }
            : data);
    bool hasPassedSkillTrace = (effectiveData?['hasPassedSkillTrace'] == true) || (localPass?['passed'] == true);
    final role = effectiveData?['role'] as String? ?? 'unknown';

    if (role == 'student' && !hasPassedSkillTrace) {
      try {
        final profSnap = await firestore.collection('student_profiles').doc(user.uid).get();
        if (profSnap.data()?['hasPassedSkillTrace'] == true) {
          hasPassedSkillTrace = true;
        } else {
          final query = await firestore
              .collection('skilltrace_attempts')
              .where('uid', isEqualTo: user.uid)
              .where('passed', isEqualTo: true)
              .limit(1)
              .get();
          hasPassedSkillTrace = query.docs.isNotEmpty;
        }
      } catch (_) {
        // If query fails or offline, fallback
      }
    }

    return AppUser.fromMap(
      user.uid,
      effectiveData,
      staffRoleClaim: resolvedStaffRole,
      hasPassedSkillTrace: hasPassedSkillTrace,
      isPremiumOverride: localPremium,
    );
  });
});

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> saveStudentOnboarding({
    required String uid,
    required String phone,
    required String name,
    required String college,
    required String department,
    required String year,
    required String gradYear,
    required String dob,
    String? collegeEmail,
    String? authEmail,
  }) async {
    final batch = _firestore.batch();
    final effectiveEmail = (collegeEmail != null && collegeEmail.isNotEmpty)
        ? collegeEmail.trim()
        : (authEmail?.trim());

    final userRef = _firestore.collection('users').doc(uid);
    batch.set(
      userRef,
      {
        'role': 'student',
        'name': name.trim(),
        'phone': phone,
        'collegeId': college.trim(),
        'department': department.trim(),
        'year': year,
        'gradYear': gradYear,
        'dob': dob,
        if (effectiveEmail != null && effectiveEmail.isNotEmpty)
          'email': effectiveEmail,
        'kycStatus': 'PENDING',
        'upiVerified': false,
        'createdAt': FieldValue.serverTimestamp(),
        'seenStudentGuide': false,
      },
      SetOptions(merge: true),
    );

    final profileRef = _firestore.collection('student_profiles').doc(uid);
    batch.set(
      profileRef,
      {
        'uid': uid,
        'track': 'General',
        'skillScore': 0,
        'level': 1,
        'ratingAvg': 0.0,
        'ratingCount': 0,
        'onTimeRate': 1.0,
        'activeGigCount': 0,
        'examWeeks': <String>[],
        'freeHoursPerWeek': 15,
        'department': department.trim(),
        'year': year,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    await batch.commit();
  }

  Future<void> saveCompanyOnboarding({
    required String uid,
    required String phone,
    required String contactName,
    required String companyName,
    required String panOrGstin,
    required String email,
  }) async {
    final cleanTaxId = panOrGstin.trim().toUpperCase();
    final isPan = cleanTaxId.length == 10;
    final isGstin = cleanTaxId.length == 15;

    // Create client_orgs document
    final orgRef = _firestore.collection('client_orgs').doc();
    await orgRef.set({
      'name': companyName.trim(),
      'pan': isPan ? cleanTaxId : '',
      'gstin': isGstin ? cleanTaxId : '',
      'plan': 'STARTER',
      'ownerUid': uid,
      'kybStatus': 'PENDING',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Update user doc
    await _firestore.collection('users').doc(uid).set(
      {
        'role': 'company',
        'name': contactName.trim(),
        'phone': phone,
        'email': email.trim(),
        'clientOrgId': orgRef.id,
        'createdAt': FieldValue.serverTimestamp(),
        'seenCompanyGuide': false,
      },
      SetOptions(merge: true),
    );
  }

  Future<void> saveRecruiterOnboarding({
    required String uid,
    required String phone,
    required String name,
    required String company,
    required String email,
  }) async {
    await _firestore.collection('users').doc(uid).set(
      {
        'role': 'recruiter',
        'name': name.trim(),
        'company': company.trim(),
        'email': email.trim(),
        'phone': phone,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> registerStaffIntent({
    required String uid,
    required String phone,
    String? email,
    String? name,
  }) async {
    await _firestore.collection('users').doc(uid).set(
      {
        'role': 'admin',
        'status': 'PENDING_STAFF_APPROVAL',
        'staffApproved': false,
        'phone': phone,
        if (email != null && email.isNotEmpty) 'email': email,
        if (name != null && name.isNotEmpty) 'name': name,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> markStudentGuideSeen(String uid) async {
    await _firestore.collection('users').doc(uid).update({
      'seenStudentGuide': true,
    });
  }

  Future<void> markCompanyGuideSeen(String uid) async {
    await _firestore.collection('users').doc(uid).update({
      'seenCompanyGuide': true,
    });
  }

  Future<void> upgradeStudentToPremium(String uid) async {
    await _firestore.collection('users').doc(uid).set({
      'studentPlan': 'premium',
      'premiumUpgradedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> recordMockPassedSkillTrace(String uid) async {
    await _firestore.collection('skilltrace_attempts').add({
      'uid': uid,
      'track': 'General',
      'answers': {},
      'quizPts': 40,
      'taskText': 'Sample task submission',
      'taskPts': 20,
      'taskFeedback': 'Good effort',
      'interviewPts': 20,
      'score': 80,
      'passed': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

final userServiceProvider = Provider<UserService>((ref) {
  return UserService();
});
