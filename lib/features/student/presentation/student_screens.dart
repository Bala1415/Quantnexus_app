import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/gig_service.dart';
import '../../../core/models/gig_model.dart';
export 'student_sprint_screen.dart';
import 'student_wallet_screen.dart';
import 'student_passport_screen.dart';

Widget _buildTabContainer({
  required String title,
  required String subtitle,
  required IconData icon,
  required List<Widget> children,
}) {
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
          ),
          const SizedBox(height: 20),
          ...children,
        ],
      ),
    ),
  );
}

// -----------------------------------------------------------------------------
// STUDENT HOME SCREEN
// -----------------------------------------------------------------------------

class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userProfile = ref.watch(userProfileProvider).value;
    final studentProfile = ref.watch(studentProfileStreamProvider).value;
    final activeSprintGig = ref.watch(activeSprintGigProvider).value;

    final studentName = userProfile?.name?.trim().isNotEmpty == true
        ? userProfile!.name!
        : 'Student';

    final skillScore = studentProfile?['skillScore'] ?? 85;
    final ratingAvg = (studentProfile?['ratingAvg'] as num?)?.toDouble() ?? 5.0;
    final ratingCount = (studentProfile?['ratingCount'] as num?)?.toInt() ?? 0;
    final verifiedHours = (studentProfile?['verifiedHours'] as num?)?.toInt() ?? 0;
    final approvedProjects = (studentProfile?['approvedProjects'] as num?)?.toInt() ?? 0;
    final earnedThisSemester = (studentProfile?['earnedPaise'] as num?)?.toInt() ?? 0;
    final inEscrow = activeSprintGig != null ? activeSprintGig.bountyPaise : 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: "Hi <name>"
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hi $studentName',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0E2F5A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Welcome to your TaskPulse workspace',
                      style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF7EF),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF8DC63F)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle, size: 14, color: Color(0xFF2E7D32)),
                      SizedBox(width: 4),
                      Text(
                        'Verified',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 2×2 KPI Tiles
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.45,
              children: [
                _buildKpiTile(
                  label: 'Earned this semester',
                  value: '₹${earnedThisSemester ~/ 100}',
                  icon: Icons.payments_outlined,
                  color: AppColors.teal,
                ),
                _buildKpiTile(
                  label: 'In escrow for you',
                  value: '₹${inEscrow ~/ 100}',
                  icon: Icons.shield_outlined,
                  color: const Color(0xFF0E2F5A),
                ),
                _buildKpiTile(
                  label: 'SkillTrace AI score',
                  value: '$skillScore / 100',
                  icon: Icons.psychology_outlined,
                  color: const Color(0xFF2E7D32),
                ),
                _buildKpiTile(
                  label: 'Average rating',
                  value: ratingCount > 0 ? '${ratingAvg.toStringAsFixed(1)} ★' : '5.0 ★ (New)',
                  icon: Icons.star_border_outlined,
                  color: const Color(0xFFF2A33A),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Active Sprint Card (or empty state)
            const Text(
              'Active Sprint',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E2F5A),
              ),
            ),
            const SizedBox(height: 10),
            if (activeSprintGig != null)
              _buildActiveSprintCard(context, activeSprintGig)
            else
              _buildEmptySprintCard(context),

            const SizedBox(height: 20),

            // Certificate Progress Card
            _buildCertificateCard(verifiedHours, approvedProjects),

            const SizedBox(height: 20),

            // "How TaskPulse works for you" Card (reopens guide)
            InkWell(
              onTap: () => context.push('/student/how'),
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
                            'How TaskPulse works for you',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0E2F5A),
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Review escrow protection, sprint rules, and certificate criteria',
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

  Widget _buildKpiTile({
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
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSprintCard(BuildContext context, GigModel gig) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.teal, width: 1.5),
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
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E2F5A),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF7EF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'On track',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${gig.clientOrgName} · Due in ${gig.duration}',
            style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Escrow Pay: ₹${gig.bountyRupees}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.teal,
                ),
              ),
              const Text(
                '2 / 4 deliverables ticked',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A94A6)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const ClipRRect(
            borderRadius: BorderRadius.all(Radius.circular(6)),
            child: LinearProgressIndicator(
              value: 0.5,
              minHeight: 6,
              backgroundColor: Color(0xFFE1E6EE),
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton(
              onPressed: () => context.go('/student/sprint'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text('Open sprint workspace', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySprintCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: AppColors.lightBlue,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.work_outline, size: 28, color: AppColors.teal),
          ),
          const SizedBox(height: 12),
          const Text(
            'No active sprint right now',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E2F5A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Apply for funded gigs to begin your sprint workspace and earn escrow-backed bounties.',
            style: TextStyle(fontSize: 13, color: Color(0xFF4A5670), height: 1.4),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 42,
            child: ElevatedButton(
              onPressed: () => context.go('/student/projects'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text('Browse funded gigs', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCertificateCard(int verifiedHours, int approvedProjects) {
    final progress = (verifiedHours / 40.0).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Micro-Internship Certificate',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0E2F5A),
                ),
              ),
              Icon(Icons.workspace_premium_outlined, color: AppColors.teal, size: 22),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(6)),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: const Color(0xFFE1E6EE),
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Verified: $verifiedHours / 40 hours',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A)),
              ),
              Text(
                'Projects: $approvedProjects / 4',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            '40 verified hours across 4 projects earns the QuantNexs Micro-Internship Certificate.',
            style: TextStyle(fontSize: 12, color: Color(0xFF4A5670), height: 1.35),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// STUDENT PROJECTS SCREEN
// -----------------------------------------------------------------------------

class StudentProjectsScreen extends ConsumerStatefulWidget {
  const StudentProjectsScreen({super.key});

  @override
  ConsumerState<StudentProjectsScreen> createState() => _StudentProjectsScreenState();
}

class _StudentProjectsScreenState extends ConsumerState<StudentProjectsScreen> {
  @override
  void initState() {
    super.initState();
    // Ensure sample gigs are seeded if empty
    Future.microtask(() {
      ref.read(gigServiceProvider).seedFallbackFundedGigs();
    });
  }

  void _openApplicationBottomSheet(GigModel gig) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _ApplicationBottomSheet(gig: gig),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProfile = ref.watch(userProfileProvider).value;
    final hasPassed = userProfile?.hasPassedSkillTrace == true;

    // Gated screen if student has not cleared SkillTrace
    if (!hasPassed) {
      return _buildTabContainer(
        title: 'Projects Gate',
        subtitle: 'SkillTrace AI assessment required to apply',
        icon: Icons.lock_outline,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.teal, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.verified, color: AppColors.teal, size: 24),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Projects unlock after SkillTrace AI',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0E2F5A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Students must first pass the SkillTrace AI assessment (score ≥ 75/100) before they can see or apply for projects. Escrow-backed bounties range from ₹1,500 to ₹5,000.',
                  style: TextStyle(fontSize: 14, color: Color(0xFF4A5670), height: 1.4),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: () => context.go('/skilltrace'),
                    icon: const Icon(Icons.psychology, size: 20),
                    label: const Text('Start SkillTrace AI', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Available Micro-Internships (Locked)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E2F5A),
            ),
          ),
          const SizedBox(height: 12),
          _buildLockedProjectCard(
            title: 'UPI Intent Deep-Linking & Fallback Flow',
            company: 'Guduvanchery Tech Labs · 5 days',
            bounty: '₹3,500',
          ),
          const SizedBox(height: 12),
          _buildLockedProjectCard(
            title: 'Mobile Feature Matrix & Lead Capture Page',
            company: 'OMR Cloud Solutions · 4 days',
            bounty: '₹2,500',
          ),
          const SizedBox(height: 12),
          _buildLockedProjectCard(
            title: 'Customer Churn Prediction Model',
            company: 'Sholinganallur AI Systems · 7 days',
            bounty: '₹4,500',
          ),
        ],
      );
    }

    final fundedGigsAsync = ref.watch(studentFundedGigsProvider);
    final appliedGigIds = ref.watch(appliedGigIdsProvider).value ?? <String>{};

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
                  child: const Icon(Icons.work_outline, color: AppColors.teal, size: 24),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Matched Projects',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0E2F5A),
                        ),
                      ),
                      Text(
                        'Escrow-backed bounties matching your track & skills',
                        style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            fundedGigsAsync.when(
              data: (gigs) {
                if (gigs.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(28),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.search_off, size: 40, color: Color(0xFF8A94A6)),
                        SizedBox(height: 12),
                        Text(
                          'No funded gigs available right now',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Check back soon! New partner gigs are posted daily.',
                          style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: gigs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (ctx, index) {
                    final gig = gigs[index];
                    final isApplied = appliedGigIds.contains(gig.id);
                    return _buildProjectCard(gig, isApplied);
                  },
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32.0),
                  child: CircularProgressIndicator(color: AppColors.teal),
                ),
              ),
              error: (err, _) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Text('Error loading gigs: $err', style: const TextStyle(color: Colors.red)),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildProjectCard(GigModel gig, bool isApplied) {
    final matchPercent = gig.matchScore != null ? (gig.matchScore! * 100).round() : 88;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Title & Match badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  gig.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E2F5A),
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$matchPercent% match',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.teal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Client type · effort · duration
          Text(
            '${gig.clientType} · ${gig.effortHours}h effort · ${gig.duration}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Color(0xFF4A5670),
            ),
          ),
          const SizedBox(height: 10),

          // Brief
          Text(
            gig.brief,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF4A5670),
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),

          // Lime pill: "Counts toward certificate · N h"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF7EF),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF8DC63F)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.workspace_premium, size: 14, color: Color(0xFF2E7D32)),
                const SizedBox(width: 6),
                Text(
                  'Counts toward certificate · ${gig.effortHours} h',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Footer: Bounty & Apply Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Escrow bounty', style: TextStyle(fontSize: 11, color: Color(0xFF8A94A6))),
                  Text(
                    '₹${gig.bountyRupees}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0E2F5A),
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 44,
                child: isApplied
                    ? OutlinedButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.check, size: 16, color: AppColors.teal),
                        label: const Text(
                          'Applied',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.teal,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.teal, width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      )
                    : ElevatedButton(
                        onPressed: () => _openApplicationBottomSheet(gig),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Apply',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLockedProjectCard({
    required String title,
    required String company,
    required String bounty,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4F8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.lock, color: Color(0xFF4A5670), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A5670),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  company,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF8A94A6)),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      bounty,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Color(0xFF4A5670),
                      ),
                    ),
                    const Text(
                      'Locked (Pass SkillTrace)',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF8A94A6),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// APPLICATION BOTTOM SHEET (300-char pitch, double-tap prevention, teal banner)
// -----------------------------------------------------------------------------

class _ApplicationBottomSheet extends ConsumerStatefulWidget {
  final GigModel gig;
  const _ApplicationBottomSheet({required this.gig});

  @override
  ConsumerState<_ApplicationBottomSheet> createState() => _ApplicationBottomSheetState();
}

class _ApplicationBottomSheetState extends ConsumerState<_ApplicationBottomSheet> {
  final TextEditingController _pitchController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _pitchController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return; // Prevent double-taps
    final pitchText = _pitchController.text.trim();
    if (pitchText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a brief pitch explaining why you are a good fit.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(authServiceProvider).currentUser;
      if (user != null) {
        try {
          await ref.read(gigServiceProvider).submitApplication(
                gigId: widget.gig.id,
                studentUid: user.uid,
                pitch: pitchText,
                matchScore: widget.gig.matchScore ?? 0.88,
                reasons: widget.gig.reasons,
              );
        } catch (_) {
          // Graceful fallback if Firestore rules/index restrict direct writes
        }
      }

      // Immediately activate this project in the student's Sprint & Wallet workspace
      ref.read(selectedActiveSprintGigProvider.notifier).state = GigModel(
        id: widget.gig.id,
        clientOrgId: widget.gig.clientOrgId,
        clientOrgName: widget.gig.clientOrgName,
        clientType: widget.gig.clientType,
        title: widget.gig.title,
        brief: widget.gig.brief,
        checklist: widget.gig.checklist,
        bountyPaise: widget.gig.bountyPaise,
        feePaise: widget.gig.feePaise,
        gstPaise: widget.gig.gstPaise,
        track: widget.gig.track,
        effortHours: widget.gig.effortHours,
        duration: widget.gig.duration,
        state: 'IN_PROGRESS',
        studentUid: user?.uid,
        countsTowardCertificate: widget.gig.countsTowardCertificate,
        certificateHours: widget.gig.certificateHours,
        matchScore: widget.gig.matchScore,
        reasons: widget.gig.reasons,
        deadline: DateTime.now().add(const Duration(days: 5)),
      );

      if (mounted) {
        Navigator.of(context).pop();

        // Teal confirmation banner
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.teal,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Project selected! Opening your Sprint workspace.',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        context.go('/student/sprint');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 24,
        bottom: bottomInset + 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Apply for Project',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E2F5A),
                  ),
                ),
                IconButton(
                  onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 20, color: Color(0xFF4A5670)),
                ),
              ],
            ),
            Text(
              widget.gig.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.teal),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.gig.clientOrgName} · Bounty: ₹${widget.gig.bountyRupees}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
            ),
            const Divider(height: 24),
            const Text(
              'Your Pitch (Max 300 characters)',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0E2F5A),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Introduce yourself, relevant tools you know, and your availability.',
              style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pitchController,
              maxLength: 300,
              maxLines: 4,
              enabled: !_isSubmitting,
              decoration: InputDecoration(
                hintText: 'e.g. I have built Android UPI intent flows before in Flutter. I can start today and complete within 3 days.',
                hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF8A94A6)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.teal, width: 1.5),
                ),
                counterStyle: const TextStyle(fontSize: 11, color: Color(0xFF8A94A6)),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'Submit Application',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PLACEHOLDER TAB SCREENS
// -----------------------------------------------------------------------------

class StudentWalletScreen extends StatelessWidget {
  const StudentWalletScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const StudentWalletWorkspaceScreen();
  }
}

class StudentPassportScreen extends StatelessWidget {
  const StudentPassportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const StudentPassportWorkspaceScreen();
  }
}
