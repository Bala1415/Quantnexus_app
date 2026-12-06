import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';

class CompanyGuideScreen extends ConsumerStatefulWidget {
  const CompanyGuideScreen({super.key});

  @override
  ConsumerState<CompanyGuideScreen> createState() => _CompanyGuideScreenState();
}

class _CompanyGuideScreenState extends ConsumerState<CompanyGuideScreen> {
  bool _isLoading = false;

  Future<void> _handleNavigation(String targetRoute) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    final user = ref.read(authServiceProvider).currentUser;
    if (user != null) {
      try {
        await ref.read(userServiceProvider).markCompanyGuideSeen(user.uid);
      } catch (_) {
        // Fallback for offline or tests
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
      context.go(targetRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = [
      {
        'number': '1',
        'title': 'Post a project',
        'description':
            'Define your deliverables, checklist criteria, and timeline using our guided AI scoping assistant or pre-tested templates.',
        'location': 'Post tab',
      },
      {
        'number': '2',
        'title': 'Fund escrow',
        'description':
            'Deposit the bounty into licensed partner escrow before work begins. Funds remain protected and under your control.',
        'location': 'Post tab',
      },
      {
        'number': '3',
        'title': 'Choose a verified student',
        'description':
            'Review top-matched candidates with verified SkillTrace AI scores, ratings, and code task benchmarks. Accept in one click.',
        'location': 'Applicants tab',
      },
      {
        'number': '4',
        'title': 'Track completion',
        'description':
            'Follow daily check-in markers, milestone progress, and automated AI risk signals directly from your dashboard.',
        'location': 'Home tab · Completion status',
      },
      {
        'number': '5',
        'title': 'Review and release payment',
        'description':
            'Inspect deliverables, automated gate checks, and code evidence. Approve release with one click or request a revision.',
        'location': 'Review tab',
      },
      {
        'number': '6',
        'title': 'Check your balance',
        'description':
            'Track active escrow holds, settled payouts, and download GST compliant tax invoices for your accounts.',
        'location': 'Payments tab',
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      appBar: AppBar(
        title: const Text('Company Guide'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0E2F5A),
        elevation: 0.5,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Page Heading
            const Text(
              'How TaskPulse works for your company',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0E2F5A),
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Follow these six structured steps to delegate engineering projects with guaranteed delivery and zero compliance friction.',
              style: TextStyle(fontSize: 13, color: Color(0xFF4A5670), height: 1.4),
            ),
            const SizedBox(height: 24),

            // Timeline of six navy-numbered steps
            ...List.generate(steps.length, (index) {
              final step = steps[index];
              final isLast = index == steps.length - 1;

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Navy-numbered circle column
                    Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: Color(0xFF0E2F5A), // Navy
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            step['number']!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: const Color(0xFF88D1D4),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),

                    // Step card
                    Expanded(
                      child: Container(
                        margin: EdgeInsets.only(bottom: isLast ? 0 : 16),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              step['title']!,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0E2F5A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step['description']!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF4A5670),
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 10),
                            // Teal line naming where it happens
                            Row(
                              children: [
                                const Icon(Icons.arrow_right_alt, color: AppColors.teal, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  step['location']!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.teal,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 32),

            // Buttons: Post your first project, Go to my dashboard
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : () => _handleNavigation('/company/post'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'Post your first project',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            const SizedBox(height: 12),

            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _isLoading ? null : () => _handleNavigation('/company/home'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0E2F5A),
                  side: const BorderSide(color: Color(0xFF0E2F5A), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  'Go to my dashboard',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
