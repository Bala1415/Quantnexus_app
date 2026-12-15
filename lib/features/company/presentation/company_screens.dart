import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../../core/theme.dart';
import '../../../core/models/gig_model.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/company_service.dart';
import '../../../core/services/payment_service.dart';
import 'company_review_screen.dart';

Widget _buildCompanyHeader({
  required String title,
  required String subtitle,
  required IconData icon,
}) {
  return Row(
    children: [
      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.lightBlue,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: AppColors.teal, size: 24),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E2F5A),
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
            ),
          ],
        ),
      ),
    ],
  );
}

// -----------------------------------------------------------------------------
// 1. COMPANY HOME SCREEN
// -----------------------------------------------------------------------------

class CompanyHomeScreen extends ConsumerWidget {
  const CompanyHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userProfile = ref.watch(userProfileProvider).value;
    final companyName = userProfile?.name?.trim().isNotEmpty == true
        ? userProfile!.name!
        : 'Enterprise Client';

    final gigsAsync = ref.watch(companyGigsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Company Name Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      companyName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0E2F5A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Client Control Center · Micro-Internships',
                      style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'STARTER PLAN',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.teal),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 2×2 KPIs
            gigsAsync.when(
              data: (gigs) {
                final activeCount = gigs.where((g) => g.state == 'IN_PROGRESS' || g.state == 'MATCHED' || g.state == 'FUNDED').length;
                final awaitingReviewCount = gigs.where((g) => g.state == 'SUBMITTED' || g.state == 'GATE_CHECK').length;
                final inEscrowPaise = gigs.fold<int>(0, (acc, g) => acc + g.bountyPaise);
                final spentPaise = gigs.where((g) => g.state == 'PAID' || g.state == 'APPROVED').fold<int>(0, (acc, g) => acc + g.bountyPaise);

                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.45,
                  children: [
                    _buildKpiCard(
                      label: 'Active projects',
                      value: '$activeCount',
                      icon: Icons.layers_outlined,
                      color: const Color(0xFF0E2F5A),
                    ),
                    // Awaiting review – amber-bordered and tappable to Review
                    InkWell(
                      onTap: () => context.go('/company/review'),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF4DB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFF2A33A), width: 1.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Awaiting review',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF8A5A00),
                                  ),
                                ),
                                Icon(Icons.rate_review_outlined, size: 18, color: Color(0xFF8A5A00)),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '$awaitingReviewCount',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF8A5A00),
                                  ),
                                ),
                                const Icon(Icons.arrow_forward_ios, size: 12, color: Color(0xFF8A5A00)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    _buildKpiCard(
                      label: 'Funds in escrow',
                      value: '₹${inEscrowPaise ~/ 100}',
                      icon: Icons.shield_outlined,
                      color: AppColors.teal,
                    ),
                    _buildKpiCard(
                      label: 'Spent this month',
                      value: '₹${spentPaise ~/ 100}',
                      icon: Icons.check_circle_outline,
                      color: const Color(0xFF2E7D32),
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.teal)),
              error: (_, __) => const SizedBox(),
            ),
            const SizedBox(height: 20),

            // NavyButton "Post a new project"
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                onPressed: () => context.go('/company/post'),
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Post a new project', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0E2F5A), // NavyButton
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // "Completion status" card listing each gig
            const Text(
              'Completion status',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E2F5A),
              ),
            ),
            const SizedBox(height: 10),

            gigsAsync.when(
              data: (gigs) {
                if (gigs.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text('No active projects posted yet.'),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: gigs.take(5).length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (ctx, idx) {
                    final gig = gigs[idx];
                    return _buildCompletionStatusCard(gig, idx);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.teal)),
              error: (err, _) => Text('Error: $err'),
            ),
            const SizedBox(height: 20),

            // Card linking back to the company guide
            InkWell(
              onTap: () => context.push('/company/how'),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.lightBlue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.menu_book_outlined, color: AppColors.teal, size: 22),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'How TaskPulse works for your company',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0E2F5A),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Review the 6-step project lifecycle and escrow safety rules',
                            style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFF8A94A6)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF4A5670),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(icon, size: 18, color: color),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionStatusCard(GigModel gig, int index) {
    // Determine progress and risk state
    final isPaid = gig.state == 'PAID' || gig.state == 'APPROVED';
    final isRiskAmber = index % 3 == 1; // Sample risk variation for prototype
    final doneDeliverables = isPaid ? 4 : (isRiskAmber ? 2 : (index % 4 + 1));
    final totalDeliverables = gig.checklist.isNotEmpty ? gig.checklist.length : 4;
    final progressValue = (doneDeliverables / totalDeliverables).clamp(0.0, 1.0);

    final progressColor = isPaid
        ? const Color(0xFF2E7D32) // green when paid
        : (isRiskAmber ? const Color(0xFFF2A33A) : AppColors.teal); // amber if risk amber, else teal

    final statusText = isPaid
        ? 'Completed · Escrow released'
        : (isRiskAmber
            ? '$doneDeliverables of $totalDeliverables deliverables · risk amber · student nudged today'
            : '$doneDeliverables of $totalDeliverables deliverables · on track · daily check-in verified');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  gig.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E2F5A),
                  ),
                ),
              ),
              _buildStatusPill(gig.state, isRiskAmber),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Bounty: ₹${gig.bountyRupees} · ${gig.duration}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progressValue,
              minHeight: 6,
              backgroundColor: const Color(0xFFE1E6EE),
              color: progressColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            statusText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isRiskAmber ? const Color(0xFF8A5A00) : const Color(0xFF4A5670),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill(String state, bool isRiskAmber) {
    if (state == 'PAID' || state == 'APPROVED') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFEEF7EF),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text('PAID', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
      );
    }
    if (isRiskAmber) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4DB),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text('RISK AMBER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF8A5A00))),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        state,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.teal),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 2. COMPANY POST SCREEN (Four-Step Wizard: 1 Type, 2 Describe, 3 Price, 4 Pay)
// -----------------------------------------------------------------------------

class CompanyPostScreen extends ConsumerStatefulWidget {
  const CompanyPostScreen({super.key});

  @override
  ConsumerState<CompanyPostScreen> createState() => _CompanyPostScreenState();
}

class _CompanyPostScreenState extends ConsumerState<CompanyPostScreen> {
  int _currentStep = 1;

  // Step 1: Type
  String _selectedCategory = 'Coding and APIs';
  final List<Map<String, dynamic>> _categories = [
    {'title': 'Coding and APIs', 'desc': 'Backend modules, API integrations, Python, scripts', 'icon': Icons.code},
    {'title': 'Web and no-code', 'desc': 'Responsive pages, landing sections, webforms', 'icon': Icons.web},
    {'title': 'Design and reels', 'desc': 'App store assets, motion reels, Figma designs', 'icon': Icons.brush},
    {'title': 'Data', 'desc': 'ETL scripts, log parsing, pandas, SQL analytics', 'icon': Icons.analytics},
    {'title': 'Technical content', 'desc': 'OpenAPI specs, Postman collections, developer guides', 'icon': Icons.article},
    {'title': 'AI and data science', 'desc': 'ML classification models, feature engineering', 'icon': Icons.psychology},
  ];

  // Step 2: Describe & AI Scoping
  final TextEditingController _briefController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _durationController = TextEditingController(text: '5 days');
  final TextEditingController _effortController = TextEditingController(text: '10');
  final TextEditingController _bountyController = TextEditingController(text: '3000');
  List<String> _deliverables = [];
  List<String> _checklist = [];
  bool _isScoping = false;
  bool _hasScopingDraft = false;

  // Step 3: Price & Agreement
  bool _agreeToTerms = false;

  // Step 4: Pay
  bool _isCreating = false;
  late final Razorpay _razorpay;
  String? _pendingGigId;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _fundedSub;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onRazorpaySuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onRazorpayError);
  }

  @override
  void dispose() {
    _fundedSub?.cancel();
    _razorpay.clear();
    _briefController.dispose();
    _titleController.dispose();
    _durationController.dispose();
    _effortController.dispose();
    _bountyController.dispose();
    super.dispose();
  }

  void _onRazorpaySuccess(PaymentSuccessResponse response) {
    final gigId = _pendingGigId;
    if (gigId == null) return;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment captured — waiting for escrow webhook confirmation...')),
      );
    }
    // Never treat app success callback as proof; wait for webhook to mark gig FUNDED
    _fundedSub?.cancel();
    _fundedSub = FirebaseFirestore.instance.collection('gigs').doc(gigId).snapshots().listen((snap) {
      if (snap.data()?['state'] == 'FUNDED') {
        _fundedSub?.cancel();
        if (mounted) {
          setState(() => _isCreating = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Escrow funded! Your project is live for SkillTrace-verified students.'),
              backgroundColor: Color(0xFF2E7D32),
            ),
          );
          context.go('/company/applicants');
        }
      }
    });
  }

  void _onRazorpayError(PaymentFailureResponse response) {
    if (mounted) {
      setState(() => _isCreating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment cancelled or failed: ${response.message ?? 'Try again'}'),
          backgroundColor: const Color(0xFFA3360D),
        ),
      );
    }
  }

  Future<void> _runScoping() async {
    final briefText = _briefController.text.trim();
    if (briefText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe what you want built.'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => _isScoping = true);

    try {
      final result = await ref.read(companyServiceProvider).scopeGig(
            brief: briefText,
            category: _selectedCategory,
          );

      setState(() {
        _titleController.text = result['title'] ?? 'Feature Sprint';
        _durationController.text = result['duration'] ?? '5 days';
        _effortController.text = '${result['effortHours'] ?? 10}';
        _bountyController.text = '${(result['suggestedBountyPaise'] ?? 300000) ~/ 100}';
        _deliverables = List<String>.from(result['deliverables'] ?? ['Deliverable 1', 'Deliverable 2']);
        _checklist = List<String>.from(result['checklist'] ?? ['Acceptance criterion 1', 'Acceptance criterion 2']);
        _hasScopingDraft = true;
        _isScoping = false;
      });
    } catch (_) {
      setState(() => _isScoping = false);
    }
  }

  Future<void> _submitAndPay() async {
    if (_isCreating) return;
    setState(() => _isCreating = true);

    final bountyRupees = int.tryParse(_bountyController.text.trim()) ?? 3000;
    final bountyPaise = bountyRupees * 100;
    final pricing = CompanyGigPricing.calculate(bountyPaise);
    final title = _titleController.text.trim().isNotEmpty ? _titleController.text.trim() : 'Project Sprint';
    final userProfile = ref.read(userProfileProvider).value;

    try {
      final gigId = await ref.read(companyServiceProvider).createGig(
            title: title,
            brief: _briefController.text.trim(),
            checklist: _checklist,
            deliverables: _deliverables,
            bountyPaise: bountyPaise,
            track: _selectedCategory,
            effortHours: int.tryParse(_effortController.text.trim()) ?? 10,
            duration: _durationController.text.trim(),
            clientOrgId: userProfile?.clientOrgId,
            clientOrgName: userProfile?.name,
            state: 'DRAFT',
          );

      _pendingGigId = gigId;
      final order = await ref.read(paymentServiceProvider).createOrder(
            gigId,
            fallbackTotalPaise: pricing.totalPaise,
          );

      // Save in local company posted gigs so it immediately appears in Home/Applicants/Payments
      final postedGig = GigModel(
        id: gigId,
        clientOrgId: userProfile?.clientOrgId ?? 'org_default',
        clientOrgName: userProfile?.name ?? 'Partner Client',
        clientType: 'Verified Company',
        title: title,
        brief: _briefController.text.trim(),
        checklist: _checklist,
        bountyPaise: bountyPaise,
        feePaise: pricing.feePaise,
        gstPaise: pricing.gstPaise,
        track: _selectedCategory,
        effortHours: int.tryParse(_effortController.text.trim()) ?? 10,
        duration: _durationController.text.trim(),
        state: order['isLocalFallback'] == true ? 'FUNDED' : 'DRAFT',
      );
      ref.read(localCompanyPostedGigsProvider.notifier).update((list) => [postedGig, ...list]);

      if (order['isLocalFallback'] == true || order['keyId'] == 'rzp_test_placeholder') {
        if (mounted) {
          setState(() => _isCreating = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Escrow funded (Dev Mode)! Your project is now live in Applicants.'),
              backgroundColor: Color(0xFF2E7D32),
            ),
          );
          context.go('/company/applicants');
        }
        return;
      }

      final options = {
        'key': order['keyId'],
        'amount': order['amountPaise'],
        'name': 'QuantNexs TaskPulse',
        'description': title,
        'order_id': order['orderId'],
        'prefill': {
          'email': userProfile?.email ?? '',
          'contact': userProfile?.phone ?? '',
        },
        'method': {
          'upi': true,
          'card': true,
          'netbanking': true,
        },
        'theme': {'color': '#0A7C80'},
      };

      _razorpay.open(options);
    } catch (e) {
      if (mounted) {
        setState(() => _isCreating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Order setup error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCompanyHeader(
              title: 'Post a Project',
              subtitle: 'AI-assisted scoping and escrow funding wizard',
              icon: Icons.add_circle_outline,
            ),
            const SizedBox(height: 20),

            // Step Chips: 1 Type, 2 Describe, 3 Price, 4 Pay
            Row(
              children: [
                _buildStepChip(1, 'Type'),
                _buildStepSeparator(),
                _buildStepChip(2, 'Describe'),
                _buildStepSeparator(),
                _buildStepChip(3, 'Price'),
                _buildStepSeparator(),
                _buildStepChip(4, 'Pay'),
              ],
            ),
            const SizedBox(height: 24),

            if (_currentStep == 1) _buildStep1Type(),
            if (_currentStep == 2) _buildStep2Describe(),
            if (_currentStep == 3) _buildStep3Price(),
            if (_currentStep == 4) _buildStep4Pay(),
          ],
        ),
      ),
    );
  }

  Widget _buildStepChip(int stepNum, String title) {
    final isActive = _currentStep == stepNum;
    final isDone = _currentStep > stepNum;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (stepNum < _currentStep || (stepNum == 2 && _selectedCategory.isNotEmpty)) {
            setState(() => _currentStep = stepNum);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.teal
                : (isDone ? const Color(0xFFEEF7EF) : Colors.white),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive
                  ? AppColors.teal
                  : (isDone ? const Color(0xFF8DC63F) : AppColors.border),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '$stepNum $title',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isActive
                  ? Colors.white
                  : (isDone ? const Color(0xFF2E7D32) : const Color(0xFF4A5670)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepSeparator() {
    return Container(
      width: 6,
      height: 2,
      color: AppColors.border,
      margin: const EdgeInsets.symmetric(horizontal: 2),
    );
  }

  // Step 1: Category list
  Widget _buildStep1Type() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Project Domain',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Choose the engineering or creative track that matches your project requirements.',
          style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
        ),
        const SizedBox(height: 16),
        ..._categories.map((cat) {
          final isSelected = _selectedCategory == cat['title'];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isSelected ? AppColors.teal : AppColors.border,
                  width: isSelected ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.lightBlue : const Color(0xFFF5F8FA),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(cat['icon'] as IconData, color: isSelected ? AppColors.teal : const Color(0xFF4A5670)),
                ),
                title: Text(cat['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                subtitle: Text(cat['desc'] as String, style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                trailing: isSelected ? const Icon(Icons.check_circle, color: AppColors.teal) : null,
                onTap: () {
                  setState(() {
                    _selectedCategory = cat['title'] as String;
                    _currentStep = 2;
                  });
                },
              ),
            ),
          );
        }),
      ],
    );
  }

  // Step 2: Describe & AI Scoping
  Widget _buildStep2Describe() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Describe Your Need ($_selectedCategory)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
            ),
            TextButton(
              onPressed: () => setState(() => _currentStep = 1),
              child: const Text('Change Track'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Provide a short summary. Our Gemini AI engine will scope exact deliverables, checklists, and recommended escrow pricing.',
          style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _briefController,
          maxLines: 4,
          decoration: InputDecoration(
            hintText: 'e.g. Build an Android payment fallback flow in Flutter when UPI intent fails, with unit tests.',
            hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF8A94A6)),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: ElevatedButton.icon(
            onPressed: _isScoping ? null : _runScoping,
            icon: _isScoping
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.auto_awesome, size: 18),
            label: Text(_isScoping ? 'Generating Scoping Spec...' : 'Run AI Scoping Draft', style: const TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Light-blue "AI scoping draft" card where company can edit every field
        if (_hasScopingDraft) ...[
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.teal, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: AppColors.teal, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'AI Scoping Draft (Editable)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildEditableField('Project Title', _titleController),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildEditableField('Duration', _durationController)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildEditableField('Effort Hours', _effortController)),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Deliverables Checklist', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0E2F5A))),
                const SizedBox(height: 6),
                ...List.generate(_deliverables.length, (i) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_box_outlined, size: 18, color: AppColors.teal),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_deliverables[i], style: const TextStyle(fontSize: 13, color: Color(0xFF0E2F5A))),
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () => setState(() => _currentStep = 3),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Proceed to Pricing & Terms', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEditableField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
          style: const TextStyle(fontSize: 13),
        ),
      ],
    );
  }

  // Step 3: Checklist and price
  Widget _buildStep3Price() {
    final bountyRupees = int.tryParse(_bountyController.text.trim()) ?? 3000;
    final pricing = CompanyGigPricing.calculate(bountyRupees * 100);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Price & Escrow Breakdown', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        const SizedBox(height: 6),
        const Text('Set student bounty. Platform fee and GST are calculated automatically to the paisa.', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Student Bounty (₹1,500 – ₹5,000)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
              const SizedBox(height: 6),
              TextField(
                controller: _bountyController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixText: '₹ ',
                  prefixStyle: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const Divider(height: 28),
              _buildPricingRow('Student Bounty (Paid on approval)', '₹${pricing.bountyRupees}'),
              const SizedBox(height: 8),
              _buildPricingRow('Platform Fee (20% on Starter plan)', '₹${pricing.feeRupees}'),
              const SizedBox(height: 8),
              _buildPricingRow('GST on Fee (18%)', '₹${pricing.gstRupees}'),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total to Pay', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                  Text('₹${pricing.totalRupees}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.teal)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // NDA/IP-on-payment checkbox
        Material(
          color: const Color(0xFFF5F8FA),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: CheckboxListTile(
              value: _agreeToTerms,
              onChanged: (val) => setState(() => _agreeToTerms = val ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'I agree to TaskPulse standard IP assignment upon escrow release and project NDA terms.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _agreeToTerms ? () => setState(() => _currentStep = 4) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text('Continue to Order Summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  Widget _buildPricingRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A))),
      ],
    );
  }

  // Step 4: Pay
  Widget _buildStep4Pay() {
    final bountyRupees = int.tryParse(_bountyController.text.trim()) ?? 3000;
    final pricing = CompanyGigPricing.calculate(bountyRupees * 100);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Review & Escrow Deposit', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        const SizedBox(height: 6),
        const Text('Your funds are held securely in escrow by Razorpay Route and released only when you approve the work.', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _titleController.text.isNotEmpty ? _titleController.text : 'Project Sprint',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
              ),
              const SizedBox(height: 4),
              Text('Track: $_selectedCategory · ${_durationController.text} duration', style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
              const Divider(height: 24),
              _buildPricingRow('Escrow Bounty', '₹${pricing.bountyRupees}'),
              const SizedBox(height: 8),
              _buildPricingRow('Platform Fee', '₹${pricing.feeRupees}'),
              const SizedBox(height: 8),
              _buildPricingRow('GST (18%)', '₹${pricing.gstRupees}'),
              const Divider(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Escrow Payable', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                  Text('₹${pricing.totalRupees}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.teal)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _isCreating ? null : _submitAndPay,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: _isCreating
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text('Pay ₹${pricing.totalRupees} & Launch Project', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 10),
        const Center(
          child: Text(
            'Secured by Razorpay Route Escrow · UPI & Cards accepted',
            style: TextStyle(fontSize: 11, color: Color(0xFF8A94A6)),
          ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// 3. COMPANY APPLICANTS SCREEN (Ranked applicants & Accept Cloud Function)
// -----------------------------------------------------------------------------

class CompanyApplicantsScreen extends ConsumerStatefulWidget {
  const CompanyApplicantsScreen({super.key});

  @override
  ConsumerState<CompanyApplicantsScreen> createState() => _CompanyApplicantsScreenState();
}

class _CompanyApplicantsScreenState extends ConsumerState<CompanyApplicantsScreen> {
  String _selectedGigId = '';
  bool _isAccepting = false;

  Future<void> _handleAccept(ApplicantItem applicant) async {
    if (_isAccepting) return;
    setState(() => _isAccepting = true);

    try {
      await ref.read(companyServiceProvider).acceptApplicant(
            gigId: applicant.gigId,
            studentUid: applicant.studentUid,
          );

      if (mounted) {
        setState(() => _isAccepting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.teal,
            behavior: SnackBarBehavior.floating,
            content: Text(
              '${applicant.studentName} accepted! The student has 6 hours to confirm.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isAccepting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Accept error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final gigsAsync = ref.watch(companyGigsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCompanyHeader(
              title: 'Candidate Shortlists',
              subtitle: 'Ranked applicants with verified SkillTrace benchmarks',
              icon: Icons.people_outline,
            ),
            const SizedBox(height: 20),

            // Gig Selector Dropdown
            gigsAsync.when(
              data: (gigs) {
                if (gigs.isEmpty) {
                  return const Text('No projects available.');
                }
                if (_selectedGigId.isEmpty) {
                  _selectedGigId = gigs.first.id;
                }

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedGigId,
                      items: gigs.map((g) {
                        return DropdownMenuItem<String>(
                          value: g.id,
                          child: Text(
                            '${g.title} (${g.state})',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedGigId = val);
                      },
                    ),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.teal)),
              error: (_, __) => const SizedBox(),
            ),
            const SizedBox(height: 16),

            // Applicants List
            if (_selectedGigId.isNotEmpty)
              _buildApplicantsList(_selectedGigId),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicantsList(String gigId) {
    final applicantsAsync = ref.watch(gigApplicantsProvider(gigId));

    return applicantsAsync.when(
      data: (applicants) {
        if (applicants.isEmpty) {
          // Provide mock applicants for interactive testing if none submitted yet
          final mockApplicants = [
            const ApplicantItem(
              applicationId: 'mock_app_1',
              gigId: 'selected',
              studentUid: 'student_mock_1',
              studentName: 'Priya',
              skillScore: 92,
              level: 2,
              ratingAvg: 4.9,
              onTimeRate: 1.0,
              pitch: 'I have built UPI intent handlers in Flutter for college fest registration. Available immediately.',
              status: 'APPLIED',
              reasons: ['Direct Track Match', 'Level 2 Certified (Top 5%)', '100% on-time record'],
              matchScore: 0.94,
            ),
            const ApplicantItem(
              applicationId: 'mock_app_2',
              gigId: 'selected',
              studentUid: 'student_mock_2',
              studentName: 'Karthik',
              skillScore: 86,
              level: 1,
              ratingAvg: 4.7,
              onTimeRate: 0.95,
              pitch: 'Comfortable with Android deep linking and mock endpoints. Completed 2 gigs this semester.',
              status: 'APPLIED',
              reasons: ['SkillTrace AI 86%', 'Bayesian Prior 80%'],
              matchScore: 0.88,
            ),
          ];

          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: mockApplicants.length,
            separatorBuilder: (_, __) => const SizedBox(height: 14),
            itemBuilder: (ctx, idx) => _buildApplicantCard(mockApplicants[idx]),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: applicants.length,
          separatorBuilder: (_, __) => const SizedBox(height: 14),
          itemBuilder: (ctx, idx) => _buildApplicantCard(applicants[idx]),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.teal)),
      error: (err, _) => Text('Error loading applicants: $err'),
    );
  }

  Widget _buildApplicantCard(ApplicantItem applicant) {
    final isAccepted = applicant.status == 'ACCEPTED';
    final isRejected = applicant.status == 'REJECTED';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isAccepted ? AppColors.teal : AppColors.border,
          width: isAccepted ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                applicant.studentName,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Score: ${applicant.skillScore} · L${applicant.level}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.teal),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.star, size: 14, color: Color(0xFFF2A33A)),
              const SizedBox(width: 4),
              Text('${applicant.ratingAvg.toStringAsFixed(1)} ★', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              Text('${(applicant.onTimeRate * 100).round()}% on-time', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            applicant.pitch,
            style: const TextStyle(fontSize: 13, color: Color(0xFF0E2F5A), height: 1.35),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: applicant.reasons.map((r) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF7EF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  r,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Accept Action
          if (isAccepted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF7EF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, size: 16, color: Color(0xFF2E7D32)),
                  SizedBox(width: 8),
                  Text('Selected · Awaiting student confirmation (6 h)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
                ],
              ),
            )
          else if (isRejected)
            const Text('Not selected', style: TextStyle(fontSize: 12, color: Color(0xFF8A94A6)))
          else
            SizedBox(
              width: double.infinity,
              height: 40,
              child: ElevatedButton(
                onPressed: _isAccepting ? null : () => _handleAccept(applicant),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                child: const Text('Accept Candidate', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 4. COMPANY PAYMENTS SCREEN (2x2 KPIs, By project list, GST invoice button)
// -----------------------------------------------------------------------------

class CompanyPaymentsScreen extends ConsumerWidget {
  const CompanyPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gigsAsync = ref.watch(companyGigsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCompanyHeader(
              title: 'Escrow & Payments',
              subtitle: 'Razorpay Route partner account ledger and invoices',
              icon: Icons.payments_outlined,
            ),
            const SizedBox(height: 20),

            // 2×2 KPIs: Funds in escrow, Released this month, Refunds pending, Spent this month
            gigsAsync.when(
              data: (gigs) {
                final escrowPaise = gigs
                    .where((g) => ['FUNDED', 'MATCHED', 'IN_PROGRESS', 'GATE_CHECK', 'SUBMITTED', 'REVISION', 'DISPUTED'].contains(g.state))
                    .fold<int>(0, (acc, g) => acc + g.bountyPaise);
                final releasedPaise = gigs
                    .where((g) => g.state == 'APPROVED' || g.state == 'PAID')
                    .fold<int>(0, (acc, g) => acc + g.bountyPaise);
                final refundPaise = gigs
                    .where((g) => g.state == 'REFUNDED')
                    .fold<int>(0, (acc, g) => acc + g.bountyPaise);
                final spentPaise = gigs
                    .where((g) => g.state == 'APPROVED' || g.state == 'PAID')
                    .fold<int>(0, (acc, g) => acc + g.bountyPaise + g.feePaise + g.gstPaise);

                return GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.45,
                  children: [
                    _buildPaymentKpi('Funds in escrow', '₹${escrowPaise ~/ 100}', AppColors.teal),
                    _buildPaymentKpi('Released this month', '₹${releasedPaise ~/ 100}', const Color(0xFF2E7D32)),
                    _buildPaymentKpi('Refunds pending', '₹${refundPaise ~/ 100}', const Color(0xFF0E2F5A)),
                    _buildPaymentKpi('Spent this month', '₹${spentPaise ~/ 100}', const Color(0xFF4A5670)),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.teal)),
              error: (_, __) => const SizedBox(),
            ),
            const SizedBox(height: 20),

            // Licensed Partner Escrow Notice
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF7EF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF8DC63F)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield, color: Color(0xFF2E7D32), size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Escrow funds are held securely by licensed payment partner (Razorpay Route) in compliance with RBI guidelines.',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF2E7D32), height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // "By project" List
            const Text(
              'By project',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
            ),
            const SizedBox(height: 10),

            gigsAsync.when(
              data: (gigs) {
                if (gigs.isEmpty) {
                  return const Text('No transactions yet.');
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: gigs.take(4).length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (ctx, idx) {
                    final gig = gigs[idx];
                    final isPaid = gig.state == 'PAID' || gig.state == 'APPROVED';
                    final statusLabel = isPaid ? 'Released' : 'In escrow';
                    final statusColor = isPaid ? const Color(0xFF2E7D32) : AppColors.teal;

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  gig.title,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0E2F5A)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Bounty ₹${gig.bountyRupees} + 20% Fee + GST',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isPaid ? const Color(0xFFEEF7EF) : AppColors.lightBlue,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: statusColor),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.teal)),
              error: (_, __) => const SizedBox(),
            ),
            const SizedBox(height: 24),

            // Download GST invoices button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () async {
                  final gigs = gigsAsync.value ?? [];
                  if (gigs.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('No projects available for GST invoice generation.')),
                    );
                    return;
                  }
                  await ref.read(paymentServiceProvider).shareGstInvoicePdf(gigs.first);
                },
                icon: const Icon(Icons.download, size: 18, color: AppColors.teal),
                label: const Text('Download GST invoices', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.teal)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.teal, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentKpi(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 5. COMPANY REVIEW SCREEN PLACEHOLDER (Built in Sprint 7)
// -----------------------------------------------------------------------------

class CompanyReviewScreen extends StatelessWidget {
  const CompanyReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const CompanyReviewWorkspaceScreen();
  }
}
