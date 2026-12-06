import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme.dart';
import '../../../core/services/gig_service.dart';
import '../../../core/services/payment_service.dart';
import '../../../core/services/user_service.dart';

class StudentWalletWorkspaceScreen extends ConsumerStatefulWidget {
  const StudentWalletWorkspaceScreen({super.key});

  @override
  ConsumerState<StudentWalletWorkspaceScreen> createState() => _StudentWalletWorkspaceScreenState();
}

class _StudentWalletWorkspaceScreenState extends ConsumerState<StudentWalletWorkspaceScreen> {
  bool _isDownloadingTds = false;

  @override
  Widget build(BuildContext context) {
    final escrowGigsAsync = ref.watch(studentEscrowGigsProvider);
    final selectedSprintGig = ref.watch(selectedActiveSprintGigProvider);
    final ledgerAsync = ref.watch(studentLedgerProvider);
    final profileAsync = ref.watch(studentProfileStreamProvider);
    final userProfile = ref.watch(userProfileProvider).value;

    final firestoreGigs = escrowGigsAsync.value ?? [];
    final gigs = [
      ...firestoreGigs,
      if (selectedSprintGig != null && !firestoreGigs.any((g) => g.id == selectedSprintGig.id))
        selectedSprintGig,
    ];
    final ledger = ledgerAsync.value ?? [];

    final heldPaise = gigs
        .where((g) => ['IN_PROGRESS', 'GATE_CHECK', 'SUBMITTED', 'REVISION', 'APPROVED'].contains(g.state))
        .fold<int>(0, (acc, g) => acc + g.bountyPaise);

    final paidPaise = ledger
        .where((l) => l['type'] == 'PAYOUT')
        .fold<int>(0, (acc, l) => acc + ((l['amountPaise'] as num?)?.toInt() ?? 0));

    final upiMasked = profileAsync.value?['upiMasked'] as String? ?? 'Not linked yet';
    final upiVerified = profileAsync.value?['pennyDropVerified'] == true;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Student Wallet',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0E2F5A)),
            ),
            const SizedBox(height: 4),
            const Text(
              'Razorpay Route escrow balances, UPI payouts & TDS statements',
              style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
            ),
            const SizedBox(height: 18),

            // KPI Tiles: Held in escrow, Paid to UPI
            Row(
              children: [
                Expanded(
                  child: _buildKpiTile('Held in escrow', '₹${heldPaise ~/ 100}', AppColors.teal, AppColors.lightBlue),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildKpiTile('Paid to UPI', '₹${paidPaise ~/ 100}', const Color(0xFF2E7D32), const Color(0xFFEEF7EF)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Payout UPI Card + Change UPI
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    upiVerified ? Icons.verified_user : Icons.account_balance_wallet_outlined,
                    color: upiVerified ? const Color(0xFF2E7D32) : AppColors.teal,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Payout UPI (Razorpay Linked)', style: TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                        Text(
                          upiMasked,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _showChangeUpiSheet,
                    child: const Text('Change payout UPI', style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Download TDS Statement
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: _isDownloadingTds
                    ? null
                    : () async {
                        setState(() => _isDownloadingTds = true);
                        try {
                          final stmt = await ref.read(paymentServiceProvider).generateTdsStatement();
                          await ref.read(paymentServiceProvider).shareTdsStatementPdf(
                                studentName: userProfile?.name ?? 'TaskPulse Student',
                                totalPaidPaise: (stmt['totalPaidPaise'] as num?)?.toInt() ?? paidPaise,
                                totalTdsPaise: (stmt['totalTdsPaise'] as num?)?.toInt() ?? 0,
                                entries: (stmt['entries'] as List<dynamic>?) ?? [],
                              );
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('TDS Statement error: $e')),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _isDownloadingTds = false);
                        }
                      },
                icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.teal),
                label: Text(
                  _isDownloadingTds ? 'Generating TDS PDF...' : 'Download TDS statement',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.teal),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.teal, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 22),

            const Text(
              'Escrow & Payout Ledger',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
            ),
            const SizedBox(height: 10),

            if (gigs.isEmpty && ledger.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'No escrow or payout transactions yet. Once a company accepts you for a gig, the held bounty appears here.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                ),
              )
            else
              ...gigs.map((g) {
                final isPaid = g.state == 'PAID';
                final isHeld = ['IN_PROGRESS', 'GATE_CHECK', 'SUBMITTED', 'REVISION', 'APPROVED'].contains(g.state);
                if (!isPaid && !isHeld) return const SizedBox.shrink();

                final pillBg = isPaid ? const Color(0xFFEEF7EF) : AppColors.lightBlue;
                final pillFg = isPaid ? const Color(0xFF2E7D32) : AppColors.teal;
                final dateStr = g.deadline != null ? DateFormat('dd MMM yyyy').format(g.deadline!) : 'Active';

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(g.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0E2F5A))),
                            const SizedBox(height: 3),
                            Text('$dateStr · ${g.clientOrgName}', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('₹${g.bountyRupees}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0E2F5A))),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(8)),
                            child: Text(
                              isPaid ? 'Paid' : 'Held',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: pillFg),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiTile(String label, String value, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: fg)),
        ],
      ),
    );
  }

  void _showChangeUpiSheet() {
    final upiCtrl = TextEditingController();
    final panCtrl = TextEditingController();
    String? err;
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Verify & Link Payout UPI', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
              const SizedBox(height: 6),
              const Text('Penny-drop verification via Razorpay Route. Only masked reference is stored.', style: TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
              const SizedBox(height: 14),
              TextField(
                controller: upiCtrl,
                decoration: const InputDecoration(labelText: 'UPI ID *', hintText: 'yourname@okaxis', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: panCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'PAN (for TDS) *', hintText: 'ABCDE1234F', border: OutlineInputBorder()),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(err!, style: const TextStyle(fontSize: 12, color: Color(0xFFA3360D))),
              ],
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!upiCtrl.text.contains('@') || panCtrl.text.trim().length != 10) {
                            setModalState(() => err = 'Enter a valid UPI ID and 10-character PAN.');
                            return;
                          }
                          setModalState(() {
                            saving = true;
                            err = null;
                          });
                          try {
                            await ref.read(paymentServiceProvider).createStudentLinkedAccount(
                                  upiId: upiCtrl.text.trim(),
                                  panNumber: panCtrl.text.trim(),
                                );
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('UPI verified & Razorpay linked account updated!'), backgroundColor: AppColors.teal),
                              );
                            }
                          } catch (e) {
                            setModalState(() {
                              saving = false;
                              err = e.toString();
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
                  child: Text(saving ? 'Verifying...' : 'Verify & Save UPI'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
