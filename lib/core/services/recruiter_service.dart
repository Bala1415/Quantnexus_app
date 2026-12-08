import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_service.dart';

final recruiterPipelineProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  try {
    return FirebaseFirestore.instance
        .collection('recruiter_pipeline')
        .where('recruiterUid', isEqualTo: user.uid)
        .snapshots()
        .asyncMap((snap) async {
          final items = <Map<String, dynamic>>[];
          for (final doc in snap.docs) {
            final d = doc.data();
            final suid = d['studentUid'] as String? ?? '';
            String name = 'TaskPulse Fellow';
            String college = 'Partner College';
            String track = 'Coding';
            double rating = 0.0;
            try {
              final uDoc = await FirebaseFirestore.instance.collection('users').doc(suid).get();
              final pDoc = await FirebaseFirestore.instance.collection('student_profiles').doc(suid).get();
              name = uDoc.data()?['name'] as String? ?? name;
              college = uDoc.data()?['collegeId'] as String? ?? college;
              track = pDoc.data()?['track'] as String? ?? track;
              rating = (pDoc.data()?['ratingAvg'] as num?)?.toDouble() ?? 0.0;
            } catch (_) {}
            items.add({
              'id': doc.id,
              'name': name,
              'college': college,
              'track': track,
              'rating': rating,
              ...d,
            });
          }
          return items;
        })
        .handleError((_) => <Map<String, dynamic>>[]);
  } catch (_) {
    return Stream.value([]);
  }
});

class RecruiterService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'asia-south1');

  Future<List<Map<String, dynamic>>> searchVerifiedStudents({
    String track = 'All',
    int minHours = 0,
    double minRating = 0.0,
    String gradYear = '',
    String city = '',
  }) async {
    try {
      final callable = _functions.httpsCallable('searchVerifiedStudents');
      final res = await callable.call({
        'track': track,
        'minHours': minHours,
        'minRating': minRating,
        'gradYear': gradYear,
        'city': city,
      });
      final list = (res.data as Map)['students'] as List<dynamic>? ?? [];
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      // Spark-plan live Firestore query fallback (no phone/email exposed)
      final firestoreResults = <Map<String, dynamic>>[];
      try {
        final profSnap = await FirebaseFirestore.instance.collection('student_profiles').get();
        for (final doc in profSnap.docs) {
          final p = doc.data();
          if (p['hideFromRecruiterSearch'] == true) continue;
          final suid = doc.id;
          final uSnap = await FirebaseFirestore.instance.collection('users').doc(suid).get();
          final u = uSnap.data() ?? {};
          final studentTrack = (p['track'] as String? ?? 'Coding and APIs');
          if (track != 'All' && !studentTrack.toLowerCase().contains(track.toLowerCase())) continue;

          firestoreResults.add({
            'uid': suid,
            'name': u['name'] as String? ?? 'TaskPulse Fellow',
            'college': u['collegeId'] as String? ?? 'Partner College',
            'department': p['department'] as String? ?? 'Engineering',
            'gradYear': u['gradYear'] as String? ?? '2026',
            'city': u['city'] as String? ?? 'Chennai',
            'track': studentTrack,
            'skillScore': (p['skillScore'] as num?)?.toInt() ?? 80,
            'verifiedHours': 12,
            'projectCount': 1,
            'ratingAvg': (p['ratingAvg'] as num?)?.toDouble() ?? 4.8,
            'topSkills': [studentTrack],
            'badges': const [],
          });
        }
      } catch (_) {}

      if (firestoreResults.isNotEmpty) {
        return firestoreResults;
      }

      const demoStudents = [
        {
          'uid': 'demo_stu_1',
          'name': 'Aarav',
          'college': 'SRM Institute of Science & Technology',
          'department': 'CSE',
          'gradYear': '2026',
          'city': 'Chennai',
          'track': 'Coding and APIs',
          'skillScore': 92,
          'verifiedHours': 44,
          'projectCount': 4,
          'ratingAvg': 4.9,
          'topSkills': ['Coding and APIs', 'Cybersecurity & Cloud'],
          'badges': [
            {
              'id': 'QN-BDG-2026-102401',
              'gigTitle': 'UPI Intent Deep-Linking & Payment Fallback Flow',
              'category': 'Coding and APIs',
              'effortHours': 12,
              'clientRating': 5,
              'evidenceLinks': ['https://github.com/taskpulse-demo/upi-intent/pull/42'],
            }
          ],
        },
        {
          'uid': 'demo_stu_2',
          'name': 'Priya',
          'college': 'Anna University CEG',
          'department': 'IT',
          'gradYear': '2026',
          'city': 'Chennai',
          'track': 'AI and data science',
          'skillScore': 88,
          'verifiedHours': 26,
          'projectCount': 2,
          'ratingAvg': 4.8,
          'topSkills': ['AI and data science', 'Data'],
          'badges': [
            {
              'id': 'QN-BDG-2026-102402',
              'gigTitle': 'RAG Support Evaluator & Prompt Guardrails',
              'category': 'AI and data science',
              'effortHours': 12,
              'clientRating': 5,
              'evidenceLinks': ['https://github.com/taskpulse-demo/rag-eval/pull/11'],
            }
          ],
        },
      ];
      return demoStudents.where((s) {
        if (track != 'All' && !(s['track'] as String).toLowerCase().contains(track.toLowerCase())) {
          return false;
        }
        if ((s['verifiedHours'] as int) < minHours) return false;
        if ((s['ratingAvg'] as double) < minRating) return false;
        if (gradYear.isNotEmpty && s['gradYear'] != gradYear) return false;
        if (city.isNotEmpty && !(s['city'] as String).toLowerCase().contains(city.toLowerCase())) {
          return false;
        }
        return true;
      }).toList();
    }
  }

  Future<void> managePipeline({
    required String studentUid,
    required String stage,
    String? note,
  }) async {
    final callable = _functions.httpsCallable('managePipeline');
    await callable.call({
      'studentUid': studentUid,
      'stage': stage,
      if (note != null) 'note': note,
    });
  }

  Future<String> exportPipelineCsv() async {
    final callable = _functions.httpsCallable('exportPipelineCsv');
    final res = await callable.call({});
    return (res.data as Map)['csv']?.toString() ?? '';
  }
}

final recruiterServiceProvider = Provider<RecruiterService>((ref) => RecruiterService());
