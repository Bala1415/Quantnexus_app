import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/gig_service.dart';

class StudentGuideScreen extends ConsumerStatefulWidget {
  const StudentGuideScreen({super.key});

  @override
  ConsumerState<StudentGuideScreen> createState() => _StudentGuideScreenState();
}

class _StudentGuideScreenState extends ConsumerState<StudentGuideScreen> {
  bool _isLoading = false;

  Future<void> _handleNavigation(String targetRoute) async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    final user = ref.read(authServiceProvider).currentUser;
    if (user != null) {
      try {
        await ref.read(userServiceProvider).markStudentGuideSeen(user.uid);
      } catch (_) {
        // Fallback for offline or test mode
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
      context.go(targetRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(studentProfileStreamProvider);
    final score = profileAsync.value?['skillScore'] ?? 85;
    final rawTrack = profileAsync.value?['track'] as String? ?? 'Coding and APIs';
    final track = rawTrack.isEmpty ? 'Coding and APIs' : rawTrack;

    final steps = [
      {
        'number': '1',
        'title': 'Pick a paid project',
        'description':
            'Matched to your track and free time; apply with a short pitch; the company chooses within 24 h and you confirm within 6 h.',
      },
      {
        'number': '2',
        'title': 'Work in your sprint workspace',
        'description':
            'Tick deliverables, daily check-in, green/amber/red badge; up to two projects, one in exam weeks.',
      },
      {
        'number': '3',
        'title': 'Run the AI pre-check, then submit',
        'description':
            'Submit unlocks when every item is ticked and the pre-check has run; work scoring 70+ goes to the company.',
      },
      {
        'number': '4',
        'title': 'Get paid by UPI',
        'description':
            'Money is already in escrow; paid on approval or automatically 48 h after you submit; one revision; QuantNexs settles disputes.',
      },
      {
        'number': '5',
        'title': 'Build your certificate',
        'description':
            'A signed badge per project; 40 verified hours across 4 projects earns the QuantNexs Micro-Internship Certificate.',
      },
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      appBar: AppBar(
        title: const Text('Student Guide'),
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
              "You're eligible. Here's how TaskPulse works for you",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0E2F5A),
                height: 1.3,
              ),
            ),
            const SizedBox(height: 16),

            // Green Banner: "SkillTrace AI cleared · score N · <track>"
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF7EF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF8DC63F), width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'SkillTrace AI cleared · score $score · $track',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E7D32),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Vertical timeline of five numbered steps
            ...List.generate(steps.length, (index) {
              final step = steps[index];
              final isLast = index == steps.length - 1;

              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Timeline indicator column
                    Column(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: const BoxDecoration(
                            color: AppColors.teal,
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
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),

            const SizedBox(height: 24),

            // Amber "House rules" card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF4DB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF2A33A), width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.gavel, color: Color(0xFF8A5A00), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'House rules',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8A5A00),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildRuleRow('Do your own work'),
                  _buildRuleRow('Tell the company early if late'),
                  _buildRuleRow('Keep payments and contact inside TaskPulse'),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Action Buttons: Browse projects, Go to my dashboard
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : () => _handleNavigation('/student/projects'),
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
                        'Browse projects',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            const SizedBox(height: 12),

            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _isLoading ? null : () => _handleNavigation('/student/home'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.teal,
                  side: const BorderSide(color: AppColors.teal, width: 1.5),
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

  Widget _buildRuleRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '• ',
            style: TextStyle(color: Color(0xFF8A5A00), fontWeight: FontWeight.bold, fontSize: 14),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF8A5A00),
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
