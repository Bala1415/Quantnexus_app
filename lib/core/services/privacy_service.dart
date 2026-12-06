import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PrivacyService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'asia-south1');

  Future<void> recordConsent({String version = '1.0'}) async {
    await _functions.httpsCallable('recordDpdpConsent').call({'version': version});
  }

  Future<Map<String, dynamic>> downloadMyData() async {
    final res = await _functions.httpsCallable('downloadMyData').call({});
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> deleteMyAccount() async {
    await _functions.httpsCallable('deleteMyAccount').call({});
  }
}

final privacyServiceProvider = Provider<PrivacyService>((ref) => PrivacyService());
