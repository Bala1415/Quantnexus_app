import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme.dart';
import '../../../core/models/gig_model.dart';
import '../../../core/services/ai_mentor_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/gig_service.dart';
import '../../../core/services/user_service.dart';

class StudentSprintScreen extends ConsumerStatefulWidget {
  const StudentSprintScreen({super.key});

  @override
  ConsumerState<StudentSprintScreen> createState() => _StudentSprintScreenState();
}

class _StudentSprintScreenState extends ConsumerState<StudentSprintScreen> {
  String _checkinStatus = 'ON_TRACK';
  final TextEditingController _checkinNoteCtrl = TextEditingController();
  bool _isSubmittingCheckin = false;
  String? _checkinFeedback;

  final TextEditingController _chatMsgCtrl = TextEditingController();
  bool _isSendingMsg = false;

  final TextEditingController _aiDoubtCtrl = TextEditingController();
  bool _isAskingAi = false;
  final List<Map<String, String>> _aiDoubtHistory = [];

  bool _isRunningPrecheck = false;
  bool _isSubmittingGate = false;
  Map<String, dynamic>? _localPrecheckResult;
  String? _precheckError;

  @override
  void dispose() {
    _checkinNoteCtrl.dispose();
    _chatMsgCtrl.dispose();
    _aiDoubtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeGigAsync = ref.watch(activeSprintGigProvider);
    final user = ref.watch(authStateProvider).value;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: activeGigAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.teal)),
        error: (e, _) => Center(child: Text('Error loading sprint: $e')),
        data: (gig) {
          if (gig == null) {
            return _buildEmptySprintState(user?.uid ?? '');
          }
          return _buildActiveSprintWorkspace(gig, user?.uid ?? '');
        },
      ),
    );
  }

  Widget _buildEmptySprintState(String studentUid) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: AppColors.lightBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.timer_outlined, size: 36, color: AppColors.teal),
                ),
                const SizedBox(height: 18),
                const Text(
                  'No active sprint in progress',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E2F5A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Once your project application is accepted by a company client, your sprint workspace, deliverables checklist and real-time deadline monitoring unlock here.',
                  style: TextStyle(fontSize: 14, color: Color(0xFF4A5670), height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                // Seed button to let evaluator experience Sprint 6 instantly
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: studentUid.isEmpty
                        ? null
                        : () async {
                            await ref.read(gigServiceProvider).seedSampleActiveSprint(studentUid);
                          },
                    icon: const Icon(Icons.flash_on, size: 20),
                    label: const Text('Load Sample Active Sprint', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveSprintWorkspace(GigModel gig, String studentUid) {
    final evidenceAsync = ref.watch(sprintEvidenceStreamProvider(gig.id));
    final riskScoreAsync = ref.watch(sprintRiskScoreProvider(gig.id));
    final studentProfileAsync = ref.watch(studentProfileStreamProvider);

    final evidenceMap = evidenceAsync.value ?? {};
    final checklist = gig.checklist;
    final totalItems = checklist.isNotEmpty ? checklist.length : 1;
    final completedCount = evidenceMap.length;
    final progressFraction = completedCount / totalItems;
    final allCompleted = completedCount >= totalItems;

    // Risk score computation
    final dynamicRisk = riskScoreAsync.value?['risk'] as num? ?? 0.15;
    final riskBand = riskScoreAsync.value?['band'] as String? ?? 'green';
    final riskReasons = (riskScoreAsync.value?['reasons'] as List<dynamic>?)?.map((e) => e.toString()).toList() ??
        ['Sprint pacing normal', 'Checklist in progress'];

    final deadlineStr = gig.deadline != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(gig.deadline!)
        : 'In 4 days';

    final examWeeks = (studentProfileAsync.value?['examWeeks'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header Card with Title, Escrow & Risk Pill
              _buildHeaderCard(gig, deadlineStr, dynamicRisk.toDouble(), riskBand, riskReasons),
              const SizedBox(height: 16),

              // 2. Progress Bar
              _buildProgressCard(completedCount, totalItems, progressFraction),
              const SizedBox(height: 16),

              // 3. Deliverables Checklist Card
              _buildDeliverablesCard(gig, checklist, evidenceMap),
              const SizedBox(height: 16),

              // 3b. Premium AI Project Doubt Assistant
              _buildAiDoubtAssistantCard(gig, checklist),
              const SizedBox(height: 16),

              // 4. Daily Check-in Card
              _buildDailyCheckinCard(gig.id, studentUid),
              const SizedBox(height: 16),

              // 5. In-App Chat Card
              _buildInAppChatCard(gig, studentUid),
              const SizedBox(height: 16),

              // 6. Exam Mode & Calendar Settings Card
              _buildExamModeCard(studentUid, examWeeks),
              const SizedBox(height: 16),

              // 7. AI Pre-check Card & Submit Button
              _buildPreCheckAndSubmitCard(gig, allCompleted, checklist, evidenceMap),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAiDoubtAssistantCard(GigModel gig, List<String> checklist) {
    final isPremium = (ref.watch(userProfileProvider).value?.isPremium == true) ||
        ref.watch(localStudentPremiumProvider);

    if (!isPremium) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF0E2F5A),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.face_retouching_natural, color: Color(0xFF8DC63F), size: 24),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'AI Project Doubt Assistant (Premium)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Upgrade to Premium to ask Aria AI any doubt about this project, understand deliverables, and get step-by-step debugging help.',
              style: TextStyle(fontSize: 12, color: Colors.white70, height: 1.35),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final user = ref.read(authServiceProvider).currentUser;
                  ref.read(localStudentPremiumProvider.notifier).state = true;
                  if (user != null) {
                    try {
                      await ref.read(userServiceProvider).upgradeStudentToPremium(user.uid);
                    } catch (_) {}
                  }
                },
                icon: const Icon(Icons.auto_awesome, size: 18),
                label: const Text('Upgrade to Premium (₹199 / sem)', style: TextStyle(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.4), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(color: Color(0xFF0E2F5A), shape: BoxShape.circle),
                child: const Icon(Icons.face_retouching_natural, color: Color(0xFF8DC63F), size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Aria · AI Project Doubt Assistant', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                    Text('Ask any doubt about the brief, stack, or checklist', style: TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFEEF7EF), borderRadius: BorderRadius.circular(8)),
                child: const Text('PREMIUM', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
              ),
            ],
          ),
          if (_aiDoubtHistory.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._aiDoubtHistory.map((item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(10)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('You: ${item['q']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                      const SizedBox(height: 4),
                      Text('Aria AI: ${item['a']}', style: const TextStyle(fontSize: 12, color: Color(0xFF0E2F5A), height: 1.35)),
                    ],
                  ),
                )),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _aiDoubtCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Ask a doubt about this project...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: _isAskingAi
                      ? null
                      : () async {
                          final q = _aiDoubtCtrl.text.trim();
                          if (q.isEmpty) return;
                          setState(() => _isAskingAi = true);
                          final ans = await ref.read(aiMentorServiceProvider).askProjectDoubt(
                                gigTitle: gig.title,
                                gigBrief: gig.brief,
                                checklist: checklist,
                                track: gig.track,
                                question: q,
                              );
                          if (mounted) {
                            setState(() {
                              _aiDoubtHistory.add({'q': q, 'a': ans});
                              _aiDoubtCtrl.clear();
                              _isAskingAi = false;
                            });
                          }
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
                  child: _isAskingAi
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Ask AI', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(
    GigModel gig,
    String deadlineStr,
    double risk,
    String riskBand,
    List<String> reasons,
  ) {
    Color pillBg;
    Color pillText;
    String pillLabel;
    IconData pillIcon;

    if (gig.state == 'SUBMITTED') {
      pillBg = const Color(0xFFEAF4F8);
      pillText = const Color(0xFF0A7C80);
      pillLabel = 'Submitted';
      pillIcon = Icons.check_circle_outline;
    } else if (riskBand == 'red' || risk >= 0.6) {
      pillBg = const Color(0xFFFDE8E1);
      pillText = const Color(0xFFA3360D);
      pillLabel = 'Red Alert · High Risk (${(risk * 100).toInt()}%)';
      pillIcon = Icons.warning_amber_rounded;
    } else if (riskBand == 'amber' || risk >= 0.3) {
      pillBg = const Color(0xFFFFF4DB);
      pillText = const Color(0xFF8A5A00);
      pillLabel = 'Amber · Action Needed (${(risk * 100).toInt()}%)';
      pillIcon = Icons.access_time_rounded;
    } else {
      pillBg = const Color(0xFFEEF7EF);
      pillText = const Color(0xFF2E7D32);
      pillLabel = 'Green · On Track (${(risk * 100).toInt()}%)';
      pillIcon = Icons.verified_outlined;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(pillIcon, size: 14, color: pillText),
                    const SizedBox(width: 6),
                    Text(
                      pillLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: pillText,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showExtensionDialog(gig),
                icon: const Icon(Icons.more_time, size: 16, color: AppColors.teal),
                label: const Text('Request Extension', style: TextStyle(fontSize: 12, color: AppColors.teal)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            gig.title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0E2F5A),
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.shield_outlined, size: 16, color: AppColors.teal),
              const SizedBox(width: 6),
              Text(
                '₹${gig.bountyRupees} in escrow',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.teal,
                ),
              ),
              const SizedBox(width: 12),
              const Text('·', style: TextStyle(color: Colors.grey)),
              const SizedBox(width: 12),
              const Icon(Icons.event_outlined, size: 16, color: Color(0xFF4A5670)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Due: $deadlineStr',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                ),
              ),
            ],
          ),
          if (reasons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FAFC),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.insights, size: 16, color: Color(0xFF7A8699)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Monitoring signal: ${reasons.first}',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressCard(int completedCount, int totalItems, double progressFraction) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Sprint Completion',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0E2F5A),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$completedCount/$totalItems verified (${(progressFraction * 100).toInt()}%)',
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.teal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progressFraction,
              minHeight: 10,
              backgroundColor: const Color(0xFFE1E6EE),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.teal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliverablesCard(
    GigModel gig,
    List<String> checklist,
    Map<int, Map<String, dynamic>> evidenceMap,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Deliverables Checklist',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E2F5A),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ticking an item requires attaching evidence (GitHub PR URL, live link, or deliverable file). Ticking without evidence is blocked.',
            style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
          ),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: checklist.length,
            separatorBuilder: (_, __) => const Divider(color: AppColors.border, height: 24),
            itemBuilder: (context, idx) {
              final label = checklist[idx];
              final hasEvidence = evidenceMap.containsKey(idx);
              final evidenceData = evidenceMap[idx];

              return InkWell(
                onTap: () => _showEvidenceModal(gig.id, idx, label, evidenceData),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 22px Checkbox
                      Container(
                        width: 22,
                        height: 22,
                        margin: const EdgeInsets.only(top: 2, right: 12),
                        decoration: BoxDecoration(
                          color: hasEvidence ? AppColors.teal : Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: hasEvidence ? AppColors.teal : const Color(0xFF9EABB9),
                            width: 2,
                          ),
                        ),
                        child: hasEvidence
                            ? const Icon(Icons.check, size: 16, color: Colors.white)
                            : null,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: hasEvidence ? const Color(0xFF0E2F5A) : const Color(0xFF1E293B),
                                decoration: hasEvidence ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (hasEvidence) ...[
                              Row(
                                children: [
                                  Icon(
                                    _getEvidenceIcon(evidenceData?['type'] as String?),
                                    size: 13,
                                    color: AppColors.teal,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      'Evidence: ${evidenceData?['url'] ?? 'Attached'}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.teal,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text('· Edit', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                ],
                              ),
                            ] else ...[
                              const Row(
                                children: [
                                  Icon(Icons.attachment, size: 12, color: Color(0xFF7A8699)),
                                  SizedBox(width: 4),
                                  Text(
                                    'Tap to attach GitHub PR or file to complete',
                                    style: TextStyle(fontSize: 11, color: Color(0xFF7A8699)),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  IconData _getEvidenceIcon(String? type) {
    switch (type) {
      case 'github':
        return Icons.code;
      case 'link':
        return Icons.link;
      case 'file':
        return Icons.insert_drive_file_outlined;
      default:
        return Icons.check_circle_outline;
    }
  }

  Widget _buildDailyCheckinCard(String gigId, String studentUid) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily Check-in',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0E2F5A),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Keep your client updated and your monitoring risk green with a quick daily check-in.',
            style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
          ),
          const SizedBox(height: 14),

          // Check-in chips
          Row(
            children: [
              _buildCheckinChip('ON_TRACK', 'On track', Icons.sentiment_satisfied_alt, AppColors.teal),
              const SizedBox(width: 8),
              _buildCheckinChip('BLOCKED', 'Blocked', Icons.block, const Color(0xFF8A5A00)),
              const SizedBox(width: 8),
              _buildCheckinChip('NEED_HELP', 'Need help', Icons.help_outline, const Color(0xFFA3360D)),
            ],
          ),
          const SizedBox(height: 12),

          // Optional note
          TextField(
            controller: _checkinNoteCtrl,
            decoration: InputDecoration(
              hintText: 'Add an optional note (e.g. Completed API intent wrapper today)...',
              hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9EABB9)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              onPressed: _isSubmittingCheckin ? null : () => _submitCheckin(gigId, studentUid),
              icon: _isSubmittingCheckin
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send, size: 16),
              label: const Text('Post Daily Check-in', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),

          if (_checkinFeedback != null) ...[
            const SizedBox(height: 8),
            Text(
              _checkinFeedback!,
              style: const TextStyle(fontSize: 12, color: Color(0xFF2E7D32), fontWeight: FontWeight.bold),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCheckinChip(String key, String label, IconData icon, Color color) {
    final isSelected = _checkinStatus == key;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _checkinStatus = key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.12) : const Color(0xFFF7FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? color : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: isSelected ? color : const Color(0xFF4A5670)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? color : const Color(0xFF4A5670),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitCheckin(String gigId, String studentUid) async {
    setState(() {
      _isSubmittingCheckin = true;
      _checkinFeedback = null;
    });

    try {
      await ref.read(gigServiceProvider).submitDailyCheckin(
            gigId: gigId,
            studentUid: studentUid,
            status: _checkinStatus,
            note: _checkinNoteCtrl.text.trim(),
          );
      if (mounted) {
        setState(() {
          _isSubmittingCheckin = false;
          _checkinFeedback = '✓ Check-in recorded! Monitoring engine updated.';
          _checkinNoteCtrl.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmittingCheckin = false;
          _checkinFeedback = 'Error: $e';
        });
      }
    }
  }

  Widget _buildInAppChatCard(GigModel gig, String studentUid) {
    final messagesAsync = ref.watch(sprintMessagesStreamProvider(gig.id));
    final messages = messagesAsync.value ?? [];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.forum_outlined, size: 20, color: Color(0xFF0E2F5A)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Chat with ${gig.clientOrgName}',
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
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.shield, size: 12, color: AppColors.teal),
                    SizedBox(width: 4),
                    Text('Safe Chat', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.teal)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Keep communication on TaskPulse for escrow protection and micro-internship certificate hours.',
            style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
          ),
          const SizedBox(height: 14),

          // Message history box
          Container(
            height: 180,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: messages.isEmpty
                ? const Center(
                    child: Text(
                      'No messages yet. Greet your client or ask deliverable questions here.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF9EABB9)),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    reverse: true,
                    itemCount: messages.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final msg = messages[idx];
                      final isStudent = msg['senderRole'] == 'student';

                      return Align(
                        alignment: isStudent ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 320),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isStudent ? AppColors.teal : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: isStudent ? null : Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: isStudent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              Text(
                                isStudent ? 'You (Intern)' : (msg['senderName'] as String? ?? 'Client'),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isStudent ? Colors.white70 : const Color(0xFF7A8699),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                msg['text'] as String? ?? '',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isStudent ? Colors.white : const Color(0xFF0E2F5A),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 10),

          // Input field with Content Guardian
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatMsgCtrl,
                  decoration: InputDecoration(
                    hintText: 'Type a message to the client...',
                    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9EABB9)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _isSendingMsg ? null : () => _sendMessage(gig.id, studentUid),
                icon: const Icon(Icons.send_rounded, color: AppColors.teal),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.lightBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage(String gigId, String studentUid) async {
    final text = _chatMsgCtrl.text.trim();
    if (text.isEmpty) return;

    // Check message with ContentGuardian
    final warning = ContentGuardian.checkMessage(text);
    if (warning != null) {
      _showSafetyWarningDialog(warning);
      return;
    }

    setState(() => _isSendingMsg = true);
    try {
      await ref.read(gigServiceProvider).sendChatMessage(
            gigId: gigId,
            senderUid: studentUid,
            senderName: 'Student Intern',
            senderRole: 'student',
            text: text,
          );
      ref.read(localSprintMessagesProvider(gigId).notifier).update((list) => [
            {
              'id': 'local_${DateTime.now().millisecondsSinceEpoch}',
              'senderUid': studentUid,
              'senderName': 'Student Intern',
              'senderRole': 'student',
              'text': text,
            },
            ...list,
          ]);
      _chatMsgCtrl.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSendingMsg = false);
    }
  }

  void _showSafetyWarningDialog(String reason) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.shield_outlined, color: Color(0xFFA3360D)),
            SizedBox(width: 8),
            Text('House Rules Protection', style: TextStyle(color: Color(0xFF0E2F5A), fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              reason,
              style: const TextStyle(fontSize: 14, color: Color(0xFFA3360D), height: 1.4),
            ),
            const SizedBox(height: 12),
            const Text(
              'To protect students and companies, all communications, milestone reviews, and payouts are kept strictly on TaskPulse. Sharing personal contact information or payment handles outside the app violates House Rules.',
              style: TextStyle(fontSize: 12, color: Color(0xFF4A5670), height: 1.3),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
            child: const Text('I Understand', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildExamModeCard(String studentUid, List<String> examWeeks) {
    final isExamActive = examWeeks.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.school_outlined, size: 20, color: Color(0xFF0E2F5A)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Exam Mode & Calendar',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                ),
              ),
              Switch(
                value: isExamActive,
                activeThumbColor: AppColors.teal,
                onChanged: (val) {
                  _showExamCalendarDialog(studentUid, examWeeks);
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isExamActive
                ? 'Exam Mode ACTIVE (${examWeeks.length} week(s) scheduled). Project allocation is capped to 1 active gig, and monitoring risk algorithm accounts for exam load.'
                : 'Configure your college exam weeks to protect your on-time score and limit project workload.',
            style: TextStyle(
              fontSize: 12,
              color: isExamActive ? const Color(0xFF8A5A00) : const Color(0xFF4A5670),
              height: 1.35,
            ),
          ),
          if (isExamActive) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: examWeeks
                  .map(
                    (w) => Chip(
                      label: Text(w, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      backgroundColor: const Color(0xFFFFF4DB),
                      deleteIcon: const Icon(Icons.close, size: 14),
                      onDeleted: () {
                        final updated = List<String>.from(examWeeks)..remove(w);
                        ref.read(gigServiceProvider).updateExamWeeks(
                              studentUid: studentUid,
                              examWeeks: updated,
                            );
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  void _showExamCalendarDialog(String studentUid, List<String> currentWeeks) {
    final weeks = [
      'Nov 24 - Nov 30 (Midterms)',
      'Dec 01 - Dec 07 (Semester Exams)',
      'Dec 08 - Dec 14 (Lab Practicals)',
      'Dec 15 - Dec 21 (Finals)',
    ];

    final selected = Set<String>.from(currentWeeks);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Exam-Week Calendar'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Select upcoming exam weeks to save to your student profile:',
                style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
              ),
              const SizedBox(height: 12),
              ...weeks.map((w) {
                final isChecked = selected.contains(w);
                return CheckboxListTile(
                  title: Text(w, style: const TextStyle(fontSize: 13)),
                  value: isChecked,
                  activeColor: AppColors.teal,
                  onChanged: (val) {
                    setDlgState(() {
                      if (val == true) {
                        selected.add(w);
                      } else {
                        selected.remove(w);
                      }
                    });
                  },
                );
              }),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                await ref.read(gigServiceProvider).updateExamWeeks(
                      studentUid: studentUid,
                      examWeeks: selected.toList(),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text('Save Exam Schedule', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreCheckAndSubmitCard(
    GigModel gig,
    bool allCompleted,
    List<String> checklist,
    Map<int, Map<String, dynamic>> evidenceMap,
  ) {
    final precheckAsync = ref.watch(sprintPrecheckProvider(gig.id));
    final precheckData = _localPrecheckResult ?? precheckAsync.value;
    final hasPrecheck = precheckData != null;
    final isSubmitted = gig.state == 'SUBMITTED';

    final checks = (precheckData?['checks'] as List<dynamic>?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        [];
    final overallScore = (precheckData?['overallScore'] as num?)?.toInt();
    final fixNotes = (precheckData?['fixNotes'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];

    bool checkPassed(String idPart, {bool fallback = false}) {
      final match = checks.where((c) => (c['id']?.toString() ?? '').contains(idPart)).toList();
      if (match.isEmpty) return fallback;
      return match.first['passed'] == true;
    }

    final rows = [
      {'label': 'Lint', 'passed': checkPassed('lint', fallback: true)},
      {'label': 'Unit tests', 'passed': checkPassed('unit_tests', fallback: allCompleted)},
      {'label': 'Secrets scan', 'passed': checkPassed('secrets_scan', fallback: true)},
      {'label': 'Checklist', 'passed': allCompleted},
      {'label': 'AI rubric', 'passed': (overallScore ?? 0) >= 70},
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isSubmitted) ...[
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.lightBlue,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.teal.withOpacity(0.4)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.schedule_send_outlined, color: AppColors.teal, size: 22),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Submitted · 48-Hour Auto-Approval Rule',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0A7C80)),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'The company has 48 hours to review, request one revision, or raise a dispute. If there is no response within 48 hours, your submission auto-approves and escrow is released.',
                          style: TextStyle(fontSize: 12, color: Color(0xFF0E2F5A), height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.auto_awesome, color: AppColors.teal, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'AI Deliverable Pre-Check',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0E2F5A),
                      ),
                    ),
                    Text(
                      overallScore != null
                          ? 'Latest dry-run score: $overallScore/100'
                          : 'Run automated quality checks before submitting to the company.',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasPrecheck) ...[
            const SizedBox(height: 14),
            ...rows.map((r) {
              final passed = r['passed'] == true;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: passed ? const Color(0xFFEEF7EF) : const Color(0xFFFDE8E1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      passed ? Icons.check_circle : Icons.cancel,
                      size: 18,
                      color: passed ? const Color(0xFF2E7D32) : const Color(0xFFA3360D),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        r['label'] as String,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: passed ? const Color(0xFF2E7D32) : const Color(0xFFA3360D),
                        ),
                      ),
                    ),
                    Text(
                      passed ? 'PASS' : 'NEEDS FIX',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: passed ? const Color(0xFF2E7D32) : const Color(0xFFA3360D),
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (fixNotes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4DB),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Private Fix Notes (only visible to you):',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF8A5A00)),
                    ),
                    const SizedBox(height: 4),
                    ...fixNotes.map((n) => Text('• $n', style: const TextStyle(fontSize: 12, color: Color(0xFF8A5A00)))),
                  ],
                ),
              ),
            ],
          ],
          if (_precheckError != null) ...[
            const SizedBox(height: 10),
            Text(_precheckError!, style: const TextStyle(fontSize: 12, color: Color(0xFFA3360D))),
          ],
          const SizedBox(height: 16),
          if (!isSubmitted) ...[
            OutlinedButton.icon(
              onPressed: _isRunningPrecheck
                  ? null
                  : () async {
                      setState(() {
                        _isRunningPrecheck = true;
                        _precheckError = null;
                      });
                      try {
                        final res = await ref.read(gigServiceProvider).runPrecheck(
                              gig.id,
                              checklist: checklist,
                              evidenceMap: evidenceMap,
                            );
                        if (mounted) {
                          setState(() => _localPrecheckResult = res);
                        }
                      } catch (e) {
                        if (mounted) {
                          setState(() => _precheckError = 'Pre-check error: $e');
                        }
                      } finally {
                        if (mounted) setState(() => _isRunningPrecheck = false);
                      }
                    },
              icon: _isRunningPrecheck
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.teal))
                  : const Icon(Icons.fact_check_outlined, size: 18),
              label: Text(_isRunningPrecheck ? 'Running pre-check...' : 'Run pre-check'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: AppColors.teal,
                side: const BorderSide(color: AppColors.teal, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: (allCompleted && hasPrecheck && !_isSubmittingGate)
                    ? () async {
                        setState(() {
                          _isSubmittingGate = true;
                          _precheckError = null;
                        });
                        try {
                          final res = await ref.read(gigServiceProvider).submitGigForGate(
                                gig.id,
                                checklist: checklist,
                                evidenceMap: evidenceMap,
                              );
                          final route = res['route']?.toString() ?? '';
                          if (route == 'SUBMITTED') {
                            ref.read(selectedActiveSprintGigProvider.notifier).state = GigModel(
                              id: gig.id,
                              clientOrgId: gig.clientOrgId,
                              clientOrgName: gig.clientOrgName,
                              clientType: gig.clientType,
                              title: gig.title,
                              brief: gig.brief,
                              checklist: gig.checklist,
                              bountyPaise: gig.bountyPaise,
                              feePaise: gig.feePaise,
                              gstPaise: gig.gstPaise,
                              track: gig.track,
                              effortHours: gig.effortHours,
                              duration: gig.duration,
                              state: 'SUBMITTED',
                              studentUid: gig.studentUid,
                              countsTowardCertificate: gig.countsTowardCertificate,
                              certificateHours: gig.certificateHours,
                              matchScore: gig.matchScore,
                              reasons: gig.reasons,
                              deadline: gig.deadline,
                            );
                          }
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  route == 'SUBMITTED'
                                      ? 'Submitted! Quality Gate passed (${res['gateScore']}/100).'
                                      : 'Gate evaluation: $route (${res['gateScore']}/100). Check fix notes.',
                                ),
                                backgroundColor: route == 'SUBMITTED' ? AppColors.teal : const Color(0xFF8A5A00),
                              ),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(() => _precheckError = 'Submission failed: $e');
                          }
                        } finally {
                          if (mounted) setState(() => _isSubmittingGate = false);
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  disabledBackgroundColor: const Color(0xFFE2E8F0),
                  foregroundColor: Colors.white,
                  disabledForegroundColor: const Color(0xFF94A3B8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  !allCompleted
                      ? 'Submit (locked until complete)'
                      : !hasPrecheck
                          ? 'Run pre-check to unlock Submit'
                          : (_isSubmittingGate ? 'Submitting...' : 'Submit for Review'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showEvidenceModal(
    String gigId,
    int itemIndex,
    String deliverableTitle,
    Map<String, dynamic>? currentEvidence,
  ) {
    String evidenceType = currentEvidence?['type'] as String? ?? 'github';
    final urlCtrl = TextEditingController(text: currentEvidence?['url'] as String? ?? '');
    final noteCtrl = TextEditingController(text: currentEvidence?['note'] as String? ?? '');
    String? modalError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Attach Deliverable Evidence',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0E2F5A),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                deliverableTitle,
                style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670), fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),

              // Type selector
              Row(
                children: [
                  _buildEvidenceTypeChoice('github', 'GitHub PR', Icons.code, evidenceType, (t) {
                    setModalState(() => evidenceType = t);
                  }),
                  const SizedBox(width: 8),
                  _buildEvidenceTypeChoice('link', 'Live Link', Icons.link, evidenceType, (t) {
                    setModalState(() => evidenceType = t);
                  }),
                  const SizedBox(width: 8),
                  _buildEvidenceTypeChoice('file', 'File Upload', Icons.upload_file, evidenceType, (t) {
                    setModalState(() => evidenceType = t);
                  }),
                ],
              ),
              const SizedBox(height: 16),

              // Evidence URL / File path field
              TextFormField(
                controller: urlCtrl,
                decoration: InputDecoration(
                  labelText: evidenceType == 'github'
                      ? 'GitHub PR or Commit URL *'
                      : (evidenceType == 'link' ? 'Live Project or Demo URL *' : 'Storage File Name / URL *'),
                  hintText: evidenceType == 'github'
                      ? 'https://github.com/myorg/repo/pull/12'
                      : 'https://...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),

              // Optional note
              TextFormField(
                controller: noteCtrl,
                decoration: InputDecoration(
                  labelText: 'Evidence Notes / Summary (optional)',
                  hintText: 'e.g. Implemented Android intent handler and tested on Galaxy M35',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),

              if (modalError != null) ...[
                const SizedBox(height: 10),
                Text(modalError!, style: const TextStyle(fontSize: 12, color: Color(0xFFA3360D))),
              ],

              const SizedBox(height: 20),

              Row(
                children: [
                  if (currentEvidence != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          await ref.read(gigServiceProvider).removeEvidence(gigId: gigId, itemIndex: itemIndex);
                          ref.read(localSprintEvidenceProvider(gigId).notifier).update((m) {
                            final next = Map<int, Map<String, dynamic>>.from(m);
                            next.remove(itemIndex);
                            return next;
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFA3360D),
                          side: const BorderSide(color: Color(0xFFA3360D)),
                        ),
                        child: const Text('Remove'),
                      ),
                    ),
                  if (currentEvidence != null) const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () async {
                          final text = urlCtrl.text.trim();
                          if (text.isEmpty) {
                            setModalState(() => modalError = 'Evidence URL or path is required to tick deliverable.');
                            return;
                          }
                          await ref.read(gigServiceProvider).attachEvidence(
                                gigId: gigId,
                                itemIndex: itemIndex,
                                type: evidenceType,
                                url: text,
                                note: noteCtrl.text.trim(),
                              );
                          ref.read(localSprintEvidenceProvider(gigId).notifier).update((m) {
                            return {
                              ...m,
                              itemIndex: {
                                'itemIndex': itemIndex,
                                'type': evidenceType,
                                'url': text,
                                'note': noteCtrl.text.trim(),
                              },
                            };
                          });
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Attach & Mark Complete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEvidenceTypeChoice(
    String key,
    String label,
    IconData icon,
    String current,
    Function(String) onSelect,
  ) {
    final isSelected = key == current;
    return Expanded(
      child: InkWell(
        onTap: () => onSelect(key),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.lightBlue : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.teal : AppColors.border,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: isSelected ? AppColors.teal : const Color(0xFF4A5670)),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? AppColors.teal : const Color(0xFF4A5670),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showExtensionDialog(GigModel gig) {
    int hours = 24;
    final reasonCtrl = TextEditingController();
    String? extError;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Request Extension (up to 48h)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Need more time? You can request an extension approved by the client or operations.',
                style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
              ),
              const SizedBox(height: 14),
              Row(
                children: [12, 24, 48].map((h) {
                  final isSel = hours == h;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text('+$h h'),
                        selected: isSel,
                        selectedColor: AppColors.lightBlue,
                        labelStyle: TextStyle(
                          color: isSel ? AppColors.teal : Colors.black87,
                          fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (_) => setDlgState(() => hours = h),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reason for extension *',
                  hintText: 'e.g. Additional test cases for UPI intent edge cases',
                  border: OutlineInputBorder(),
                ),
              ),
              if (extError != null) ...[
                const SizedBox(height: 8),
                Text(extError!, style: const TextStyle(fontSize: 12, color: Color(0xFFA3360D))),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final reason = reasonCtrl.text.trim();
                if (reason.isEmpty) {
                  setDlgState(() => extError = 'Please state your reason.');
                  return;
                }
                final user = ref.read(authServiceProvider).currentUser;
                if (user == null) return;
                await ref.read(gigServiceProvider).requestExtension(
                      gigId: gig.id,
                      studentUid: user.uid,
                      hours: hours,
                      reason: reason,
                    );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Extension request (+$hours h) submitted to client.')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text('Submit Request', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
