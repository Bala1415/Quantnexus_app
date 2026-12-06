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
        });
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
