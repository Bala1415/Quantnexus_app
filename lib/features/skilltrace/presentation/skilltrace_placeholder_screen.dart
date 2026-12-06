import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';

class SkillTracePlaceholderScreen extends ConsumerStatefulWidget {
  const SkillTracePlaceholderScreen({super.key});

  @override
  ConsumerState<SkillTracePlaceholderScreen> createState() =>
      _SkillTracePlaceholderScreenState();
}

class _SkillTracePlaceholderScreenState
    extends ConsumerState<SkillTracePlaceholderScreen> {
  bool _isPassing = false;

  Future<void> _mockPass() async {
    setState(() => _isPassing = true);
    final user = ref.read(authServiceProvider).currentUser;
    if (user != null) {
      await ref.read(userServiceProvider).recordMockPassedSkillTrace(user.uid);
    }
    if (mounted) {
      setState(() => _isPassing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('SkillTrace AI Assessment'),
        actions: [
          TextButton(
            onPressed: () => ref.read(authServiceProvider).signOut(),
            child: const Text('Sign out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.teal, width: 2),
                  ),
                  child: const Icon(Icons.psychology_outlined,
                      size: 54, color: AppColors.teal),
                ),
                const SizedBox(height: 24),
                const Text(
                  'SkillTrace AI Assessment Gate',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E2F5A),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Students must first pass the SkillTrace AI assessment (score ≥ 75/100) before they can see or apply for paid micro-internship projects.',
                  style: TextStyle(fontSize: 14, color: Color(0xFF4A5670), height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: AppColors.border),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.check_circle_outline, color: AppColors.teal, size: 20),
                            SizedBox(width: 8),
                            Expanded(child: Text('Step 1: Track Selection & 3 Aptitude Questions (40 pts)')),
                          ],
                        ),
                        SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.check_circle_outline, color: AppColors.teal, size: 20),
                            SizedBox(width: 8),
                            Expanded(child: Text('Step 2: Practical Skill Task Submission (30 pts)')),
                          ],
                        ),
                        SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(Icons.check_circle_outline, color: AppColors.teal, size: 20),
                            SizedBox(width: 8),
                            Expanded(child: Text('Step 3: 3 Video/Text Interview Answers (30 pts)')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isPassing ? null : _mockPass,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: _isPassing
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Pass Assessment (Sprint 3 Preview)',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Sprint 3 will deliver the full interactive assessment engine.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
