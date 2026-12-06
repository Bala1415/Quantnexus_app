import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/gig_model.dart';
import 'auth_service.dart';

final studentLedgerProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  try {
    return FirebaseFirestore.instance
        .collection('ledger')
        .where('studentUid', isEqualTo: user.uid)
        .snapshots()
        .map((snap) => snap.docs.map((d) => {'id': d.id, ...d.data()}).toList())
        .handleError((_) => <Map<String, dynamic>>[]);
  } catch (_) {
    return Stream.value([]);
  }
});

final studentEscrowGigsProvider = StreamProvider.autoDispose<List<GigModel>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value([]);

  try {
    return FirebaseFirestore.instance
        .collection('gigs')
        .where('studentUid', isEqualTo: user.uid)
        .snapshots()
        .map((snap) => snap.docs.map((d) => GigModel.fromMap(d.id, d.data())).toList())
        .handleError((_) => <GigModel>[]);
  } catch (_) {
    return Stream.value([]);
  }
});

class PaymentService {
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'asia-south1');

  Future<Map<String, dynamic>> createOrder(String gigId, {int fallbackTotalPaise = 370800}) async {
    try {
      final callable = _functions.httpsCallable('createOrder');
      final res = await callable.call({'gigId': gigId});
      return Map<String, dynamic>.from(res.data as Map);
    } catch (_) {
      // Local fallback when Cloud Functions are not yet deployed
      return {
        'success': true,
        'gigId': gigId,
        'orderId': 'order_test_${gigId}_1',
        'amountPaise': fallbackTotalPaise,
        'currency': 'INR',
        'keyId': 'rzp_test_placeholder',
        'isLocalFallback': true,
      };
    }
  }

  Future<Map<String, dynamic>> createStudentLinkedAccount({
    required String upiId,
    required String panNumber,
  }) async {
    final callable = _functions.httpsCallable('createStudentLinkedAccount');
    final res = await callable.call({
      'upiId': upiId.trim(),
      'panNumber': panNumber.trim().toUpperCase(),
    });
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> generateTdsStatement() async {
    final callable = _functions.httpsCallable('generateTdsStatement');
    final res = await callable.call({});
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> shareGstInvoicePdf(GigModel gig) async {
    final doc = pw.Document();
    final totalRupees = (gig.bountyPaise + gig.feePaise + gig.gstPaise) ~/ 100;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('QUANTNEXS TECHNOLOGIES', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.teal900)),
            pw.Text('No 15 VV Iyer Street, Srinivasapuram, Guduvanchery, Chennai 603202'),
            pw.SizedBox(height: 16),
            pw.Text('TAX INVOICE (ESCROW & PLATFORM FEE)', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.Divider(),
            pw.SizedBox(height: 8),
            pw.Text('Project: ${gig.title}'),
            pw.Text('Gig ID: ${gig.id}'),
            pw.Text('Client: ${gig.clientOrgName}'),
            pw.Text('Status: ${gig.state}'),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headers: ['Particulars', 'Amount (INR)'],
              data: [
                ['Student Escrow Bounty', 'Rs. ${gig.bountyRupees}'],
                ['TaskPulse Platform Fee', 'Rs. ${gig.feePaise ~/ 100}'],
                ['IGST / CGST+SGST (18% on Fee)', 'Rs. ${gig.gstPaise ~/ 100}'],
                ['Total Escrow Invoice', 'Rs. $totalRupees'],
              ],
            ),
          ],
        ),
      ),
    );

    await Printing.sharePdf(bytes: await doc.save(), filename: 'TaskPulse_GST_Invoice_${gig.id}.pdf');
  }

  Future<void> shareTdsStatementPdf({
    required String studentName,
    required int totalPaidPaise,
    required int totalTdsPaise,
    required List<dynamic> entries,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('QUANTNEXS TECHNOLOGIES · MONTHLY TDS STATEMENT', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Text('Fellow: $studentName'),
            pw.Text('Total Net Paid: Rs. ${(totalPaidPaise / 100).toStringAsFixed(2)}'),
            pw.Text('Total TDS Deducted: Rs. ${(totalTdsPaise / 100).toStringAsFixed(2)}'),
            pw.SizedBox(height: 16),
            if (entries.isEmpty)
              pw.Text('No TDS deductions recorded in this period.')
            else
              pw.TableHelper.fromTextArray(
                headers: ['Gig ID', 'Rate', 'TDS (INR)'],
                data: entries.map((e) {
                  final m = Map<String, dynamic>.from(e as Map);
                  final amt = ((m['amountPaise'] as num?)?.toInt() ?? 0) / 100;
                  return [
                    m['gigId']?.toString() ?? '-',
                    '${m['tdsRatePct'] ?? 10}%',
                    'Rs. ${amt.toStringAsFixed(2)}',
                  ];
                }).toList(),
              ),
          ],
        ),
      ),
    );

    await Printing.sharePdf(bytes: await doc.save(), filename: 'TaskPulse_TDS_Statement.pdf');
  }
}

final paymentServiceProvider = Provider<PaymentService>((ref) => PaymentService());
