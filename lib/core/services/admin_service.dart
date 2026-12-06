import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final adminStudentsStreamProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('users')
      .where('role', isEqualTo: 'student')
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'uid': d.id, ...d.data()}).toList())
      .handleError((_) => <Map<String, dynamic>>[]);
});

final adminDisputesStreamProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('disputes')
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList())
      .handleError((_) => <Map<String, dynamic>>[]);
});

final adminTicketsStreamProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('tickets')
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList())
      .handleError((_) => <Map<String, dynamic>>[]);
});

final adminCertQueueProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('certificate_queue')
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList())
      .handleError((_) => <Map<String, dynamic>>[]);
});

final adminCredentialsStreamProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('credentials')
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList())
      .handleError((_) => <Map<String, dynamic>>[]);
});

final adminRiskGigsProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('risk_scores')
      .snapshots()
      .map((snap) => snap.docs.map((d) => {'gigId': d.id, ...d.data()}).toList())
      .handleError((_) => <Map<String, dynamic>>[]);
});

class AdminService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'asia-south1');

  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final res = await _functions.httpsCallable('adminGetDashboardStats').call({});
      return Map<String, dynamic>.from(res.data as Map);
    } catch (_) {
      // Spark-plan direct Firestore fallback
      try {
        final gigsSnap = await FirebaseFirestore.instance.collection('gigs').get();
        int gmvPaise = 0;
        int revPaise = 0;
        int approved = 0;
        for (final doc in gigsSnap.docs) {
          final g = doc.data();
          if (g['state'] == 'APPROVED' || g['state'] == 'PAID') {
            approved++;
            gmvPaise += (g['bountyPaise'] as num?)?.toInt() ?? 0;
            revPaise += (g['feePaise'] as num?)?.toInt() ?? 0;
          }
        }
        return {
          'gmvPaise': gmvPaise,
          'takeRevenuePaise': revPaise,
          'projectsApproved': approved,
          'disputeRatePct': 0,
        };
      } catch (_) {
        return {
          'gmvPaise': 0,
          'takeRevenuePaise': 0,
          'projectsApproved': 0,
          'disputeRatePct': 0,
        };
      }
    }
  }

  Future<void> setStaffRole(String uid, String staffRole) async {
    await _functions.httpsCallable('setStaffRole').call({'uid': uid, 'staffRole': staffRole});
  }

  Future<String> exportStudentsCsv() async {
    final res = await _functions.httpsCallable('adminExportStudentsCsv').call({});
    return (res.data as Map)['csv']?.toString() ?? '';
  }

  Future<String> operationsAction(String gigId, String action, {String? reason}) async {
    final res = await _functions.httpsCallable('adminOperationsAction').call({
      'gigId': gigId,
      'action': action,
      if (reason != null) 'reason': reason,
    });
    return (res.data as Map)['outcome']?.toString() ?? 'Done';
  }

  Future<void> qualityAction(String gigId, String action, String reason) async {
    await _functions.httpsCallable('adminQualityAction').call({
      'gigId': gigId,
      'action': action,
      'reason': reason,
    });
  }

  Future<void> decideDispute(String disputeId, String outcome, String staffNotes) async {
    await _functions.httpsCallable('decideDispute').call({
      'disputeId': disputeId,
      'outcome': outcome,
      'staffNotes': staffNotes,
    });
  }

  Future<void> financeAction(String action, {String? targetId, int? amountPaise, String? secondApproverUid, double? tdsRatePct}) async {
    await _functions.httpsCallable('adminFinanceAction').call({
      'action': action,
      if (targetId != null) 'targetId': targetId,
      if (amountPaise != null) 'amountPaise': amountPaise,
      if (secondApproverUid != null) 'secondApproverUid': secondApproverUid,
      if (tdsRatePct != null) 'tdsRatePct': tdsRatePct,
    });
  }

  Future<void> approveCertificate(String uid) async {
    await _functions.httpsCallable('approveCertificate').call({'uid': uid});
  }

  Future<void> revokeCredential(String id, String reason) async {
    await _functions.httpsCallable('revokeCredential').call({'id': id, 'reason': reason});
  }

  Future<void> supportAction(String action, {String? ticketId, String? replyText, String? targetUid}) async {
    await _functions.httpsCallable('adminSupportAction').call({
      'action': action,
      if (ticketId != null) 'ticketId': ticketId,
      if (replyText != null) 'replyText': replyText,
      if (targetUid != null) 'targetUid': targetUid,
    });
  }

  Future<void> updateSettings(Map<String, dynamic> settings) async {
    await _functions.httpsCallable('adminUpdatePlatformSettings').call({'settings': settings});
  }
}

final adminServiceProvider = Provider<AdminService>((ref) => AdminService());
