import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/theme.dart';
import '../../../core/services/credential_service.dart';

class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key});

  @override
  ConsumerState<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends ConsumerState<VerifyScreen> {
  final TextEditingController _certController = TextEditingController();
  bool _isVerifying = false;
  Map<String, dynamic>? _result;
  String? _error;

  @override
  void dispose() {
    _certController.dispose();
    super.dispose();
  }

  Future<void> _verifyId([String? overrideId]) async {
    final id = (overrideId ?? _certController.text).trim();
    if (id.isEmpty) {
      setState(() => _error = 'Please enter a valid Credential ID.');
      return;
    }
    if (overrideId != null) {
      _certController.text = id;
    }
    setState(() {
      _isVerifying = true;
      _error = null;
      _result = null;
    });
    try {
      final res = await ref.read(credentialServiceProvider).verifyCredential(id);
      if (mounted) {
        setState(() => _result = res);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Verification error: $e');
      }
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  void _openQrScanner() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: 420,
        child: Column(
          children: [
            AppBar(
              title: const Text('Scan Credential QR'),
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              automaticallyImplyLeading: false,
              actions: [
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            Expanded(
              child: MobileScanner(
                onDetect: (capture) {
                  for (final barcode in capture.barcodes) {
                    final raw = barcode.rawValue;
                    if (raw != null && raw.isNotEmpty) {
                      final id = raw.contains('/verify/') ? raw.split('/verify/').last.trim() : raw.trim();
                      Navigator.pop(ctx);
                      _verifyId(id);
                      break;
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Verify Credential',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
            ),
            const SizedBox(height: 8),
            const Text(
              'Enter a Credential ID or scan a QR code to verify its Ed25519 signature.',
              style: TextStyle(fontSize: 14, color: Color(0xFF4A5670)),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _certController,
              decoration: InputDecoration(
                labelText: 'Credential ID',
                hintText: 'e.g. QN-BDG-2026-102400 or QN-MIC-2026-102400',
                prefixIcon: const Icon(Icons.verified_outlined, color: AppColors.teal),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isVerifying ? null : () => _verifyId(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.search),
                      label: Text(_isVerifying ? 'Verifying...' : 'Verify', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: _openQrScanner,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.teal,
                        side: const BorderSide(color: AppColors.teal, width: 1.5),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan QR', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(color: Color(0xFFA3360D), fontWeight: FontWeight.w600)),
            ],
            if (_result != null) ...[
              const SizedBox(height: 22),
              _buildResultCard(_result!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(Map<String, dynamic> res) {
    final status = res['status']?.toString() ?? 'NOT_FOUND';
    final isValid = status == 'VALID';
    final borderColor = isValid ? const Color(0xFF2E7D32) : const Color(0xFFA3360D);
    final bgColor = isValid ? const Color(0xFFEEF7EF) : const Color(0xFFFDE8E1);
    final label = isValid ? 'Valid' : (status == 'REVOKED' ? 'Revoked' : 'Not found');
    final facts = (res['keyFacts'] as Map?)?.cast<String, dynamic>() ?? {};

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(isValid ? Icons.check_circle : Icons.cancel, size: 18, color: borderColor),
                const SizedBox(width: 6),
                Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: borderColor)),
              ],
            ),
          ),
          if (res['found'] == true) ...[
            const SizedBox(height: 14),
            _detailRow('Credential ID', res['id']?.toString() ?? ''),
            _detailRow('Holder', res['holderName']?.toString() ?? ''),
            _detailRow('Type', res['type']?.toString() ?? ''),
            _detailRow('Issued At', res['issuedAt']?.toString() ?? ''),
            _detailRow('Signature Valid', res['signatureValid'] == true ? 'Yes (Ed25519)' : 'No'),
            if (facts['gigTitle'] != null) _detailRow('Project', facts['gigTitle'].toString()),
            if (facts['effortHours'] != null) _detailRow('Verified Hours', '${facts['effortHours']} h'),
            if (res['revokedReason'] != null) _detailRow('Revocation Reason', res['revokedReason'].toString()),
          ] else
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text('No matching credential was found in the QuantNexs registry.'),
            ),
        ],
      ),
    );
  }

  Widget _detailRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(k, style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)))),
          Expanded(child: Text(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A)))),
        ],
      ),
    );
  }
}
