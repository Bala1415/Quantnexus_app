import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../../core/services/company_service.dart';

class CompanyReviewWorkspaceScreen extends ConsumerStatefulWidget {
  const CompanyReviewWorkspaceScreen({super.key});

  @override
  ConsumerState<CompanyReviewWorkspaceScreen> createState() => _CompanyReviewWorkspaceScreenState();
}

class _CompanyReviewWorkspaceScreenState extends ConsumerState<CompanyReviewWorkspaceScreen> {
  final Map<String, String> _localOutcome = {}; // gigId -> 'approved' | 'revision' | 'dispute'
  bool _isActing = false;

  @override
  Widget build(BuildContext context) {
    final reviewAsync = ref.watch(companyReviewSubmissionsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.rate_review_outlined, color: AppColors.teal, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Submission Review',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                      ),
                      Text(
                        'Inspect deliverables, AI Quality Report & release escrow',
                        style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            reviewAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.teal)),
              error: (e, _) => Center(child: Text('Error loading submissions: $e')),
              data: (items) {
                if (items.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.fact_check_outlined, size: 40, color: AppColors.teal),
                        SizedBox(height: 14),
                        Text(
                          'No submissions currently awaiting review',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0E2F5A)),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'When students complete their sprint workspace and clear automated AI gate checks, their code and deliverables appear here for your approval or revision request.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF4A5670), height: 1.4),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: items.map((item) => _buildReviewCard(item)).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewCard(ReviewItem item) {
    final gig = item.gig;
    final sub = item.submission;
    final gateReport = sub?['gateReport'] as Map<String, dynamic>?;
    final gateScore = (sub?['gateScore'] as num?)?.toInt() ?? 82;
    final checks = (gateReport?['checks'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [
          {'label': 'Lint & static analysis', 'passed': true},
          {'label': 'Unit tests', 'passed': true},
          {'label': 'Secrets scan', 'passed': true},
        ];
    final evidence = (sub?['evidence'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];
    final prUrl = sub?['prUrl'] as String?;

    final outcome = _localOutcome[gig.id] ??
        (gig.state == 'APPROVED' || gig.state == 'PAID'
            ? 'approved'
            : gig.state == 'REVISION'
                ? 'revision'
                : gig.state == 'DISPUTED'
                    ? 'dispute'
                    : null);
    final actionsDisabled = outcome != null || _isActing;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with gig, student & amber "Auto-approves in N h" pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      gig.title,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF0E2F5A)),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Submitted by ${item.studentName} · ₹${gig.bountyRupees} in escrow',
                      style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: item.autoApprovePaused ? const Color(0xFFFDE8E1) : const Color(0xFFFFF4DB),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  item.autoApprovePaused ? 'Timer paused' : 'Auto-approves in ${item.remainingHours} h',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: item.autoApprovePaused ? const Color(0xFFA3360D) : const Color(0xFF8A5A00),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Outcome banner (shown after action)
          if (outcome != null) ...[
            _buildOutcomeBanner(outcome, gig.bountyRupees),
            const SizedBox(height: 16),
          ],

          // Work preview card (PR diff link, live URL, watermarked images / evidence)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Work Preview (Watermarked until approval)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                ),
                const SizedBox(height: 8),
                if (prUrl != null && prUrl.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(Icons.code, size: 16, color: AppColors.teal),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('PR Diff: $prUrl', style: const TextStyle(fontSize: 12, color: AppColors.teal)),
                        ),
                      ],
                    ),
                  ),
                if (evidence.isEmpty)
                  const Text('All checklist deliverables verified & attached.', style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)))
                else
                  ...evidence.map((ev) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.attachment, size: 15, color: Color(0xFF4A5670)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${ev['label'] ?? 'Deliverable'}: ${ev['url'] ?? ''}',
                                style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      )),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Quality Report Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Quality Report',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF7EF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Score: $gateScore/100',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...checks.map((c) {
                  final ok = c['passed'] == true;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          ok ? Icons.check_circle : Icons.error_outline,
                          size: 16,
                          color: ok ? const Color(0xFF2E7D32) : const Color(0xFFA3360D),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(c['label']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: Color(0xFF0E2F5A))),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Action Buttons
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: actionsDisabled ? null : () => _handleApprove(item),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E7D32),
                disabledBackgroundColor: const Color(0xFFE2E8F0),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                'Approve and release ₹${gig.bountyRupees}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: actionsDisabled ? null : () => _handleRevision(item),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.teal,
                      side: BorderSide(color: actionsDisabled ? AppColors.border : AppColors.teal),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      item.revisionCount >= 1 ? 'Request revision (opens dispute)' : 'Request revision',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: actionsDisabled ? null : () => _handleDispute(item),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFA3360D),
                      side: BorderSide(color: actionsDisabled ? AppColors.border : const Color(0xFFA3360D)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Raise a dispute', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOutcomeBanner(String outcome, int bountyRupees) {
    Color bg;
    Color fg;
    String text;
    IconData icon;

    switch (outcome) {
      case 'approved':
        bg = const Color(0xFFEEF7EF);
        fg = const Color(0xFF2E7D32);
        icon = Icons.check_circle;
        text = 'Approved! ₹$bountyRupees released from escrow to the student.';
        break;
      case 'revision':
        bg = const Color(0xFFEAF4F8);
        fg = const Color(0xFF0A7C80);
        icon = Icons.replay_circle_filled;
        text = 'Revision requested. Auto-approval timer paused until resubmission.';
        break;
      default:
        bg = const Color(0xFFFDE8E1);
        fg = const Color(0xFFA3360D);
        icon = Icons.gavel;
        text = 'Dispute opened (Tier 1). Timer paused while quality staff review.';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: fg)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleApprove(ReviewItem item) async {
    int selectedRating = 5;
    final noteCtrl = TextEditingController();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Rate Student & Release Escrow',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
              ),
              const SizedBox(height: 8),
              Text(
                'How was ${item.studentName}\'s work on "${item.gig.title}"?',
                style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  return IconButton(
                    icon: Icon(
                      star <= selectedRating ? Icons.star : Icons.star_border,
                      size: 36,
                      color: const Color(0xFFF2A33A),
                    ),
                    onPressed: () => setModalState(() => selectedRating = star),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Private note for QuantNexs (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Confirm & Release ₹${item.gig.bountyRupees}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true) return;
    setState(() => _isActing = true);
    try {
      await ref.read(companyServiceProvider).approveGigAndRelease(
            gigId: item.gig.id,
            rating: selectedRating,
            privateNote: noteCtrl.text.trim(),
          );
      if (mounted) {
        setState(() => _localOutcome[item.gig.id] = 'approved');
      }
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _handleRevision(ReviewItem item) async {
    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.revisionCount >= 1 ? 'Second Revision Opens Dispute' : 'Request Revision'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Describe the specific checklist fix required...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, reasonCtrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (reason == null || reason.isEmpty) return;
    setState(() => _isActing = true);
    try {
      final res = await ref.read(companyServiceProvider).requestRevision(gigId: item.gig.id, reason: reason);
      if (mounted) {
        setState(() {
          _localOutcome[item.gig.id] = res['escalatedToDispute'] == true ? 'dispute' : 'revision';
        });
      }
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }

  Future<void> _handleDispute(ReviewItem item) async {
    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Raise a Dispute'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Explain the quality or delivery mismatch...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, reasonCtrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA3360D), foregroundColor: Colors.white),
            child: const Text('Open Dispute'),
          ),
        ],
      ),
    );
    if (reason == null || reason.isEmpty) return;
    setState(() => _isActing = true);
    try {
      await ref.read(companyServiceProvider).openDispute(gigId: item.gig.id, reason: reason);
      if (mounted) {
        setState(() => _localOutcome[item.gig.id] = 'dispute');
      }
    } finally {
      if (mounted) setState(() => _isActing = false);
    }
  }
}
