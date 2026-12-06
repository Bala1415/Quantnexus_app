import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'auth_service.dart';

final studentCredentialsProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  try {
    return FirebaseFirestore.instance
        .collection('credentials')
        .where('studentUid', isEqualTo: user.uid)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList())
        .handleError((_) => <Map<String, dynamic>>[]);
  } catch (_) {
    return Stream.value([]);
  }
});

class CredentialService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'asia-south1');

  Future<Map<String, dynamic>> verifyCredential(String id) async {
    final callable = _functions.httpsCallable('verifyCredentialCall');
    final res = await callable.call({'id': id.trim()});
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> updatePrivacySettings({
    required String uid,
    bool? hideEarnings,
    bool? hideClientNames,
    bool? hideFromRecruiterSearch,
  }) async {
    await FirebaseFirestore.instance.collection('student_profiles').doc(uid).set(
      {
        if (hideEarnings != null) 'hideEarnings': hideEarnings,
        if (hideClientNames != null) 'hideClientNames': hideClientNames,
        if (hideFromRecruiterSearch != null) 'hideFromRecruiterSearch': hideFromRecruiterSearch,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> shareCertificatePdf(Map<String, dynamic> cert) async {
    final doc = pw.Document();
    final id = cert['id']?.toString() ?? 'QN-MIC';
    final holder = cert['studentName']?.toString() ?? 'TaskPulse Fellow';
    final hours = cert['totalHours'] ?? 40;
    final projects = cert['projectCount'] ?? 4;
    final verifyUrl = cert['verifyUrl']?.toString() ?? 'https://taskpulse-dev-5db73.web.app/verify/$id';
    final skills = (cert['skills'] as List<dynamic>?)?.join(', ') ?? 'Software Engineering';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4.landscape,
        build: (ctx) => pw.Container(
          padding: const pw.EdgeInsets.all(28),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColor.fromInt(0xFF0A7C80), width: 4),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text('QUANTNEXS TECHNOLOGIES', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF0E2F5A))),
                      pw.Text('TaskPulse Micro-Internship Certificate', style: pw.TextStyle(fontSize: 13, color: PdfColor.fromInt(0xFF0A7C80))),
                    ],
                  ),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: verifyUrl,
                    width: 72,
                    height: 72,
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('This certifies that', style: const pw.TextStyle(fontSize: 12)),
                  pw.SizedBox(height: 4),
                  pw.Text(holder, style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF0E2F5A))),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'has successfully completed $hours verified project hours across $projects approved industry micro-internships on TaskPulse.',
                    style: const pw.TextStyle(fontSize: 14),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text('Verified Skills: $skills', style: const pw.TextStyle(fontSize: 12)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Credential ID: $id', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  pw.Text('Signed with QuantNexs Ed25519 Key · $verifyUrl', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    await Printing.sharePdf(bytes: await doc.save(), filename: 'TaskPulse_Certificate_$id.pdf');
  }
}

final credentialServiceProvider = Provider<CredentialService>((ref) => CredentialService());
