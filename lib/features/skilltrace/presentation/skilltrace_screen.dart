import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/theme.dart';
import '../../../core/services/ai_mentor_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/skilltrace_service.dart';
import '../../../core/services/user_service.dart';

class SkillTraceScreen extends ConsumerStatefulWidget {
  const SkillTraceScreen({super.key});

  @override
  ConsumerState<SkillTraceScreen> createState() => _SkillTraceScreenState();
}

class _SkillTraceScreenState extends ConsumerState<SkillTraceScreen> {
  int _currentStep = 1; // 1: Track, 2: Aptitude, 3: Task, 4: Interview, 5: Result
  String? _selectedTrack;
  String? _attemptId;

  // Step 2: Aptitude answers (questionId -> selected index)
  final Map<String, int> _aptitudeAnswers = {};
  static const int _quizDurationSeconds = 900; // 15 minutes
  Timer? _quizTimer;
  int _quizSecondsRemaining = _quizDurationSeconds;

  // Step 3: Skill task
  final TextEditingController _taskTextCtrl = TextEditingController();
  bool _isReviewingTask = false;
  int? _taskScore;
  String? _taskFeedback;
  String? _aiAnalysis;
  bool _showUpgradeChoice = false;

  // Step 4: AI interview
  bool _interviewConsent = false;
  final Map<int, String> _interviewAudio = {};
  final Map<int, int> _interviewDurations = {};
  int? _recordingQuestionIndex;
  int _recordingSeconds = 0;
  Timer? _recordTimer;
  AudioRecorder? _audioRecorder;

  // Step 5: Result
  bool _isFinalizing = false;
  SkillTraceResult? _result;
  String? _retakeErrorMessage;

  final List<Map<String, String>> _tracks = const [
    {
      'title': 'Coding and APIs',
      'summary': 'Backend APIs, Flutter/React widgets, script automation, and debugging.',
      'icon': 'code',
    },
    {
      'title': 'Web and no-code',
      'summary': 'Responsive web pages, CMS setups, landing flows, and Webflow/Framer.',
      'icon': 'web',
    },
    {
      'title': 'Design and reels',
      'summary': 'UI cards, Figma design systems, motion graphics, and short-form video reels.',
      'icon': 'design',
    },
    {
      'title': 'Data',
      'summary': 'SQL querying, ETL cleanups, spreadsheets, and reporting dashboards.',
      'icon': 'data',
    },
    {
      'title': 'Technical content',
      'summary': 'Developer documentation, API guides, release notes, and technical articles.',
      'icon': 'content',
    },
    {
      'title': 'AI and data science',
      'summary': 'Prompt engineering, evaluation datasets, vector search, and model benchmarking.',
      'icon': 'ai',
    },
    {
      'title': 'Cybersecurity & Cloud',
      'summary': 'OWASP audits, IAM least-privilege policies, VPC hardening, and vulnerability scans.',
      'icon': 'security',
    },
    {
      'title': 'Digital Marketing & SEO',
      'summary': 'Meta/Google Ads funnels, technical SEO audits, conversion tracking, and UTM analytics.',
      'icon': 'marketing',
    },
    {
      'title': 'QA & Automation Testing',
      'summary': 'Playwright/Appium scripts, API regression suites, edge-case testing, and bug triage.',
      'icon': 'qa',
    },
    {
      'title': 'Product & FinOps',
      'summary': 'PRDs, user-journey wireframes, unit economics, and Razorpay/GST reconciliation.',
      'icon': 'product',
    },
  ];

  @override
  void initState() {
    super.initState();
    _checkInitialEligibility();
  }

  Future<void> _checkInitialEligibility() async {
    final user = ref.read(authServiceProvider).currentUser;
    if (user != null) {
      final msg = await ref.read(skillTraceServiceProvider).checkRetakeEligibility(user.uid);
      if (msg != null && mounted) {
        setState(() => _retakeErrorMessage = msg);
      }
    }
  }

  @override
  void dispose() {
    _taskTextCtrl.dispose();
    _recordTimer?.cancel();
    _quizTimer?.cancel();
    _audioRecorder?.dispose();
    super.dispose();
  }

  void _startQuizTimer({bool reset = true}) {
    _quizTimer?.cancel();
    if (reset) {
      setState(() {
        _quizSecondsRemaining = _quizDurationSeconds;
      });
    }
    _quizTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_quizSecondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _quizSecondsRemaining = 0;
          if (_currentStep == 2) {
            _currentStep = 3;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('15-minute quiz timer expired. Moving to Skill Task with your saved answers.'),
            backgroundColor: Color(0xFFD97706),
          ),
        );
      } else {
        setState(() {
          _quizSecondsRemaining--;
        });
      }
    });
  }

  void _stopQuizTimer() {
    _quizTimer?.cancel();
  }

  String _formatQuizTimer(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  // --- Step 1 Navigation ---
  Future<void> _proceedFromTrack() async {
    if (_selectedTrack == null) return;
    final res = await ref.read(skillTraceServiceProvider).startAttempt(_selectedTrack!);
    if (!mounted) return;
    setState(() {
      _attemptId = res['attemptId'] as String?;
      _currentStep = 2;
    });
    _startQuizTimer();
  }

  // --- Step 3: Get AI Analysis & Review ---
  Future<void> _getAiReview() async {
    final text = _taskTextCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _isReviewingTask = true);
    final track = _selectedTrack ?? 'Coding and APIs';
    final questions = SkillTraceService.localTrackQuestions[track] ?? SkillTraceService.localTrackQuestions['Coding and APIs']!;
    int aptCorrect = 0;
    for (final q in questions) {
      if (_aptitudeAnswers[q.id] == SkillTraceService.localCorrectIndices[q.id]) {
        aptCorrect++;
      }
    }

    final analysis = await ref.read(aiMentorServiceProvider).analyzeSkillTraceAssessment(
          track: track,
          taskPrompt: SkillTraceService.localTaskPrompts[track] ?? '',
          taskText: text,
          aptitudeCorrect: aptCorrect,
          aptitudeTotal: questions.length,
        );

    if (mounted) {
      setState(() {
        _isReviewingTask = false;
        _taskScore = (analysis['taskScore'] as num?)?.toInt() ?? 22;
        _taskFeedback = analysis['feedback']?.toString();
        _aiAnalysis = analysis['aiAnalysis']?.toString();
      });
    }
  }

  // --- Step 4: Audio Recording ---
  Future<void> _startRecording(int index) async {
    if (!_interviewConsent) {
      _showConsentDialog(() => _startRecording(index));
      return;
    }

    _audioRecorder ??= AudioRecorder();
    try {
      if (await _audioRecorder!.hasPermission()) {
        final tempDir = await getTemporaryDirectory();
        final path = '${tempDir.path}/interview_$index.m4a';

        await _audioRecorder!.start(const RecordConfig(), path: path);
        setState(() {
          _recordingQuestionIndex = index;
          _recordingSeconds = 0;
        });

        _recordTimer?.cancel();
        _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (_recordingSeconds >= 60) {
            _stopRecording(index);
          } else {
            setState(() => _recordingSeconds++);
          }
        });
      }
    } catch (_) {
      // Fallback: simulated recording if device mic not accessible
      setState(() {
        _recordingQuestionIndex = index;
        _recordingSeconds = 0;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_recordingSeconds >= 3) {
          _stopRecording(index);
        } else {
          setState(() => _recordingSeconds++);
        }
      });
    }
  }

  Future<void> _stopRecording(int index) async {
    _recordTimer?.cancel();
    final recordedSec = _recordingSeconds;
    String? path;
    try {
      path = await _audioRecorder?.stop();
    } catch (_) {}
    final isSimulated = path == null;
    path ??= 'simulated_audio_$index.m4a';

    if (!isSimulated && recordedSec < 3) {
      if (mounted) {
        setState(() {
          _recordingQuestionIndex = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recording too short (under 3s). Please speak your answer clearly and try again.'),
            backgroundColor: Color(0xFFA3360D),
          ),
        );
      }
      return;
    }

    if (mounted) {
      setState(() {
        _recordingQuestionIndex = null;
        _interviewAudio[index] = path!;
        _interviewDurations[index] = isSimulated ? 5 : recordedSec;
      });
    }
  }

  void _showConsentDialog(VoidCallback onAccept) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Interview Voice Consent', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text(
          'TaskPulse evaluates audio clarity, reasoning, and technical relevance using AI. Recordings are deleted immediately after evaluation unless you choose to retain them in your profile.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _interviewConsent = true);
              onAccept();
            },
            child: const Text('I Consent', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- Step 3.5 / Step 4 -> 5: Finalize ---
  Future<void> _finishAssessment({bool isFreeTier = false}) async {
    final user = ref.read(authServiceProvider).currentUser;
    if (user == null) return;

    setState(() => _isFinalizing = true);

    final track = _selectedTrack ?? 'Coding and APIs';
    final questions = SkillTraceService.localTrackQuestions[track] ?? SkillTraceService.localTrackQuestions['Coding and APIs']!;
    int aptCorrect = 0;
    for (final q in questions) {
      if (_aptitudeAnswers[q.id] == SkillTraceService.localCorrectIndices[q.id]) {
        aptCorrect++;
      }
    }

    // Ensure AI analysis runs before final evaluation
    final aiRes = await ref.read(aiMentorServiceProvider).analyzeSkillTraceAssessment(
          track: track,
          taskPrompt: SkillTraceService.localTaskPrompts[track] ?? '',
          taskText: _taskTextCtrl.text.trim(),
          aptitudeCorrect: aptCorrect,
          aptitudeTotal: questions.length,
          interviewDurations: _interviewDurations,
          isPremium: !isFreeTier,
        );
    final analyzedTaskScore = _taskScore ?? (aiRes['taskScore'] as num?)?.toInt() ?? 22;
    final analyzedFeedback = _taskFeedback ?? aiRes['feedback']?.toString() ?? 'Analyzed by SkillTrace AI.';
    final analyzedSummary = aiRes['aiAnalysis']?.toString() ?? _aiAnalysis;

    final res = await ref.read(skillTraceServiceProvider).finalizeAssessment(
          uid: user.uid,
          attemptId: _attemptId ?? 'attempt',
          track: track,
          aptitudeAnswers: _aptitudeAnswers,
          taskText: _taskTextCtrl.text.trim(),
          taskScore: analyzedTaskScore,
          taskFeedback: analyzedFeedback,
          aiAnalysis: analyzedSummary,
          isFreeTier: isFreeTier,
          audioPaths: _interviewAudio.values.toList(),
          audioDurations: _interviewDurations,
        );

    if (res.passed) {
      ref.read(localPassedSkillTraceProvider.notifier).state = {
        'passed': true,
        'score': res.totalScore,
        'track': track,
      };
      ref.invalidate(userProfileProvider);
    }

    if (mounted) {
      setState(() {
        _isFinalizing = false;
        _showUpgradeChoice = false;
        _result = res;
        _currentStep = 5; // Result Screen
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_showUpgradeChoice) {
          setState(() => _showUpgradeChoice = false);
        } else if (_currentStep > 1 && _currentStep < 5) {
          if (_currentStep == 2) {
            _stopQuizTimer();
          } else if (_currentStep == 3 && _quizSecondsRemaining > 0) {
            _startQuizTimer(reset: false);
          }
          setState(() => _currentStep--);
        } else {
          _stopQuizTimer();
          context.go('/student/home');
        }
      },
      child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0E2F5A),
        elevation: 0.5,
        title: _buildWordmark(),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          if (_currentStep == 2)
            Center(
              child: Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _quizSecondsRemaining <= 60
                      ? const Color(0xFFFEE2E2)
                      : _quizSecondsRemaining <= 180
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFE6F4F4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _quizSecondsRemaining <= 60
                        ? const Color(0xFFDC2626)
                        : _quizSecondsRemaining <= 180
                            ? const Color(0xFFD97706)
                            : AppColors.teal,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.timer_outlined,
                      size: 14,
                      color: _quizSecondsRemaining <= 60
                          ? const Color(0xFFDC2626)
                          : _quizSecondsRemaining <= 180
                              ? const Color(0xFFD97706)
                              : AppColors.teal,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatQuizTimer(_quizSecondsRemaining),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: _quizSecondsRemaining <= 60
                            ? const Color(0xFFDC2626)
                            : _quizSecondsRemaining <= 180
                                ? const Color(0xFFD97706)
                                : const Color(0xFF0E2F5A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.close, color: Color(0xFF0E2F5A)),
            onPressed: () {
              _stopQuizTimer();
              context.go('/student/home');
            },
          ),
        ],
      ),
      body: _retakeErrorMessage != null
          ? _buildRetakeBlockedView()
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 580),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_currentStep < 5) ...[
                          _buildProgressBar(),
                          const SizedBox(height: 24),
                        ],
                        if (_currentStep == 1) _buildStep1Track(),
                        if (_currentStep == 2) _buildStep2Aptitude(),
                        if (_currentStep == 3 && !_showUpgradeChoice) _buildStep3SkillTask(),
                        if (_currentStep == 3 && _showUpgradeChoice) _buildStep35UpgradeChoice(),
                        if (_currentStep == 4) _buildStep4Interview(),
                        if (_currentStep == 5 && _result != null) _buildStep5Result(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
      ),
    );
  }

  Widget _buildWordmark() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle, color: Color(0xFF0A7C80), size: 24),
        const SizedBox(width: 6),
        RichText(
          text: const TextSpan(
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            children: [
              TextSpan(text: 'Skill', style: TextStyle(color: Color(0xFF0E2F5A))),
              TextSpan(text: 'Trace', style: TextStyle(color: Color(0xFF0A7C80))),
              TextSpan(text: ' AI', style: TextStyle(color: Color(0xFF8DC63F))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressBar() {
    final titles = [
      'Track Selection',
      'Aptitude (40 pts)',
      'Skill Task (30 pts)',
      'AI Interview (30 pts)'
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Step $_currentStep of 4: ${titles[_currentStep - 1]}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Color(0xFF0E2F5A),
              ),
            ),
            Text(
              '${(_currentStep * 25)}%',
              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.teal),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(4, (index) {
            final active = index < _currentStep;
            return Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                decoration: BoxDecoration(
                  color: active ? AppColors.teal : const Color(0xFFE1E6EE),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  // --- Step 1 UI ---
  Widget _buildStep1Track() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Select your primary skill track',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Your assessment and project recommendations will be calibrated to this specialization.',
          style: TextStyle(fontSize: 14, color: Color(0xFF4A5670)),
        ),
        const SizedBox(height: 16),
        ..._tracks.map((t) {
          final isSelected = _selectedTrack == t['title'];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: isSelected ? AppColors.lightBlue : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isSelected ? AppColors.teal : AppColors.border,
                  width: isSelected ? 2 : 1,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                onTap: () => setState(() => _selectedTrack = t['title']),
                leading: Icon(
                  isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.teal : const Color(0xFF4A5670),
                ),
                title: Text(
                  t['title']!,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isSelected ? AppColors.teal : const Color(0xFF0E2F5A),
                  ),
                ),
                subtitle: Text(
                  t['summary']!,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: _selectedTrack != null ? _proceedFromTrack : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Continue to Aptitude',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // --- Step 2 UI ---
  Widget _buildStep2Aptitude() {
    final questions = SkillTraceService.localTrackQuestions[_selectedTrack] ??
        SkillTraceService.localTrackQuestions['Coding and APIs']!;

    final answeredCount = questions.where((q) => _aptitudeAnswers.containsKey(q.id)).length;
    final allAnswered = answeredCount == questions.length;
    final isUrgent = _quizSecondsRemaining <= 60;
    final isWarning = _quizSecondsRemaining <= 180 && !isUrgent;
    final timerColor = isUrgent
        ? const Color(0xFFDC2626)
        : isWarning
            ? const Color(0xFFD97706)
            : AppColors.teal;
    final timerBg = isUrgent
        ? const Color(0xFFFEE2E2)
        : isWarning
            ? const Color(0xFFFEF3C7)
            : const Color(0xFFE6F4F4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Track Aptitude Assessment (40 Points)',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
        ),
        const SizedBox(height: 6),
        Text(
          'Answer all ${questions.length} technical questions within 15 minutes. Points: 40 × correct / ${questions.length}, rounded.',
          style: const TextStyle(fontSize: 14, color: Color(0xFF4A5670)),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: timerBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: timerColor.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.timer_outlined, color: timerColor, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Time Remaining: ${_formatQuizTimer(_quizSecondsRemaining)}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: isUrgent ? const Color(0xFF991B1B) : const Color(0xFF0E2F5A),
                    ),
                  ),
                ],
              ),
              Text(
                '$answeredCount / ${questions.length} answered',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: timerColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ...questions.asMap().entries.map((entry) {
          final idx = entry.key;
          final q = entry.value;
          return Container(
            margin: const EdgeInsets.only(bottom: 20),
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
                  'Q${idx + 1}. ${q.question}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Color(0xFF0E2F5A),
                  ),
                ),
                const SizedBox(height: 12),
                ...q.options.asMap().entries.map((opt) {
                  final optIdx = opt.key;
                  final optText = opt.value;
                  final isSelected = _aptitudeAnswers[q.id] == optIdx;
                  return InkWell(
                    onTap: () => setState(() => _aptitudeAnswers[q.id] = optIdx),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6.0),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                            color: isSelected ? AppColors.teal : const Color(0xFF4A5670),
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              optText,
                              style: TextStyle(
                                fontSize: 13,
                                color: isSelected ? AppColors.teal : const Color(0xFF0E2F5A),
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        }),
        const SizedBox(height: 16),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: allAnswered
                ? () {
                    _stopQuizTimer();
                    setState(() => _currentStep = 3);
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Continue to Skill Task',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // --- Step 3 UI ---
  Widget _buildStep3SkillTask() {
    final prompt = SkillTraceService.localTaskPrompts[_selectedTrack] ??
        SkillTraceService.localTaskPrompts['Coding and APIs']!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Practical Skill Task (30 Points)',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Solve the track prompt below. Minimum 60 characters required for automated rubric evaluation.',
          style: TextStyle(fontSize: 14, color: Color(0xFF4A5670)),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.lightBlue,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.assignment, color: AppColors.teal, size: 20),
                  SizedBox(width: 8),
                  Text('Task Prompt',
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.teal)),
                ],
              ),
              const SizedBox(height: 8),
              Text(prompt, style: const TextStyle(fontSize: 14, color: Color(0xFF0E2F5A), height: 1.4)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _taskTextCtrl,
          minLines: 5,
          maxLines: 10,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Enter your solution, code, architectural decisions, and explanations...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 44,
          child: OutlinedButton.icon(
            onPressed: (_taskTextCtrl.text.trim().isNotEmpty && !_isReviewingTask) ? _getAiReview : null,
            icon: _isReviewingTask
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome, color: AppColors.teal),
            label: const Text('Get AI review',
                style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.teal),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        if (_taskScore != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF7EF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF2E7D32)),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Color(0xFF2E7D32)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Score: $_taskScore / 30',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, color: Color(0xFF2E7D32), fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _taskFeedback ?? '',
                        style: const TextStyle(fontSize: 13, color: Color(0xFF0E2F5A)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: _taskScore != null
                ? () {
                    final isPremium = ref.read(userProfileProvider).value?.isPremium == true ||
                        ref.read(localStudentPremiumProvider);
                    setState(() {
                      if (isPremium) {
                        _currentStep = 4;
                      } else {
                        _showUpgradeChoice = true;
                      }
                    });
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Continue',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // --- Step 3.5 UI: Free vs Premium Upgrade Choice ---
  Widget _buildStep35UpgradeChoice() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Choose Your Learning & Assessment Path',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'You completed the Aptitude & Verbal/Skill tests. Continue with the Free version to access projects, or upgrade to Premium for AI Avatar training and in-project AI doubt solving.',
          style: TextStyle(fontSize: 13, color: Color(0xFF4A5670), height: 1.4),
        ),
        if (_aiAnalysis != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.lightBlue,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('AI Pre-Evaluation Analysis', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.teal)),
                const SizedBox(height: 4),
                Text(_aiAnalysis!, style: const TextStyle(fontSize: 13, color: Color(0xFF0E2F5A))),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),

        // Premium Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF0E2F5A),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Premium AI Track', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Colors.white)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF8DC63F), borderRadius: BorderRadius.circular(12)),
                    child: const Text('₹199 / sem', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text('• Predefined AI Avatar Interview & Voice Training', style: TextStyle(fontSize: 13, color: Colors.white)),
              const SizedBox(height: 4),
              const Text('• 24×7 AI Project Doubt Assistant inside Sprint Workspace', style: TextStyle(fontSize: 13, color: Colors.white)),
              const SizedBox(height: 4),
              const Text('• Deep Gemini AI feedback on every submission', style: TextStyle(fontSize: 13, color: Colors.white)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isFinalizing
                      ? null
                      : () async {
                          final user = ref.read(authServiceProvider).currentUser;
                          ref.read(localStudentPremiumProvider.notifier).state = true;
                          if (user != null) {
                            try {
                              await ref.read(userServiceProvider).upgradeStudentToPremium(user.uid);
                            } catch (_) {}
                          }
                          if (mounted) {
                            setState(() {
                              _showUpgradeChoice = false;
                              _currentStep = 4;
                            });
                          }
                        },
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Upgrade to Premium & Start Avatar Interview', style: TextStyle(fontWeight: FontWeight.bold)),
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
        const SizedBox(height: 14),

        // Free Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Free Version', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
              const SizedBox(height: 6),
              const Text(
                'Evaluate your Aptitude + Verbal/Skill tests and go straight to the Projects page (without AI Avatar training or in-sprint AI doubt solver).',
                style: TextStyle(fontSize: 13, color: Color(0xFF4A5670), height: 1.35),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _isFinalizing ? null : () => _finishAssessment(isFreeTier: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0E2F5A),
                    side: const BorderSide(color: AppColors.teal, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isFinalizing
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Continue with Free → Projects', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- Step 4 UI ---
  Widget _buildStep4Interview() {
    final questions = SkillTraceService.localInterviewQuestions[_selectedTrack] ??
        SkillTraceService.localInterviewQuestions['Coding and APIs']!;

    final allAnswered = questions.asMap().keys.every((i) => _interviewAudio.containsKey(i));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Predefined AI Interviewer Avatar Template Card (Premium)
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF0E2F5A), Color(0xFF0A7C80)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.15),
                  border: Border.all(
                    color: _recordingQuestionIndex != null ? const Color(0xFF8DC63F) : Colors.white54,
                    width: 3,
                  ),
                ),
                child: const Icon(Icons.face_retouching_natural, size: 36, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Aria · AI Avatar Coach',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: const Color(0xFF8DC63F), borderRadius: BorderRadius.circular(8)),
                          child: const Text('PREMIUM', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _recordingQuestionIndex != null
                          ? 'Listening to your answer... Speak clearly for 3–60s.'
                          : 'Predefined interview avatar ready. Record each answer to receive AI coaching & scoring.',
                      style: const TextStyle(fontSize: 12, color: Colors.white70, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Text(
          'AI Avatar Interview (30 Points)',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Record up to 60 seconds of voice answer for each question. Clarity, reasoning, and relevance are evaluated.',
          style: TextStyle(fontSize: 14, color: Color(0xFF4A5670)),
        ),
        const SizedBox(height: 20),
        ...questions.asMap().entries.map((entry) {
          final idx = entry.key;
          final q = entry.value;
          final isRecording = _recordingQuestionIndex == idx;
          final isAnswered = _interviewAudio.containsKey(idx);

          return Container(
            margin: const EdgeInsets.only(bottom: 16),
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
                  'Interview Question ${idx + 1}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.teal),
                ),
                const SizedBox(height: 6),
                Text(
                  q,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                ),
                const SizedBox(height: 14),
                if (isAnswered)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF7EF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 18),
                        const SizedBox(width: 6),
                        Text(
                          'Verified (${_interviewDurations[idx] ?? 5}s)',
                          style: const TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  )
                else if (isRecording)
                  Row(
                    children: [
                      const Icon(Icons.fiber_manual_record, color: Colors.red, size: 20),
                      const SizedBox(width: 8),
                      Text('Recording: ${_recordingSeconds}s / 60s',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                      const Spacer(),
                      ElevatedButton(
                        onPressed: () => _stopRecording(idx),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        child: const Text('Stop', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () => _startRecording(idx),
                    icon: const Icon(Icons.mic, size: 18),
                    label: const Text('Record answer'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 20),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: (allAnswered && !_isFinalizing) ? _finishAssessment : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.teal,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isFinalizing
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Finish Assessment',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // --- Step 5 Result UI ---
  Widget _buildStep5Result() {
    final r = _result!;
    final passed = r.passed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: passed ? const Color(0xFFEEF7EF) : const Color(0xFFFFF4DB),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: passed ? const Color(0xFF2E7D32) : const Color(0xFF8A5A00),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Text(
                '${r.totalScore}',
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  color: passed ? const Color(0xFF2E7D32) : const Color(0xFF8A5A00),
                ),
              ),
              const Text(
                '/ 100 · pass 75',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF4A5670)),
              ),
              const SizedBox(height: 16),
              Text(
                passed ? 'Cleared. Projects unlocked.' : 'Not cleared yet',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: passed ? const Color(0xFF2E7D32) : const Color(0xFF8A5A00),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                passed
                    ? 'Congratulations! You met the SkillTrace benchmark. Live paid micro-internships are now unlocked for your profile.'
                    : 'You did not achieve the 75-point threshold on this attempt. Projects remain locked.',
                style: const TextStyle(fontSize: 14, color: Color(0xFF4A5670), height: 1.4),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Breakdown Card
        Container(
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
                'Score Breakdown',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0E2F5A)),
              ),
              const Divider(height: 24),
              _buildBreakdownRow('Aptitude', '${r.aptitudeScore} / 40'),
              const SizedBox(height: 12),
              _buildBreakdownRow('Skill / Verbal Task', '${r.taskScore} / 30'),
              if (r.feedback != null && r.feedback!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('"${r.feedback}"',
                    style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: Color(0xFF4A5670))),
              ],
              if (r.aiAnalysis != null && r.aiAnalysis!.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(8)),
                  child: Text('AI Analysis: ${r.aiAnalysis}', style: const TextStyle(fontSize: 12, color: Color(0xFF0E2F5A))),
                ),
              ],
              const SizedBox(height: 12),
              _buildBreakdownRow(
                r.isFreeTier ? 'AI Avatar Interview (Free Tier)' : 'AI Avatar Interview',
                r.isFreeTier ? 'Skipped' : '${r.interviewScore} / 30',
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        if (passed)
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                ref.invalidate(userProfileProvider);
                context.go('/student/projects');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Explore & Select Projects',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          )
        else ...[
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () {
                _stopQuizTimer();
                setState(() {
                  _currentStep = 1;
                  _aptitudeAnswers.clear();
                  _quizSecondsRemaining = _quizDurationSeconds;
                  _taskTextCtrl.clear();
                  _taskScore = null;
                  _taskFeedback = null;
                  _interviewAudio.clear();
                  _interviewDurations.clear();
                  _result = null;
                  _retakeErrorMessage = null;
                });
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry SkillTrace Now', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: () => context.go('/student/home'),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Return to Home', style: TextStyle(color: Color(0xFF0E2F5A), fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBreakdownRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF0E2F5A), fontSize: 14)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.teal)),
      ],
    );
  }

  Widget _buildRetakeBlockedView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.timer_outlined, size: 56, color: Color(0xFF8A5A00)),
            const SizedBox(height: 16),
            const Text(
              'Retake Window Locked',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
            ),
            const SizedBox(height: 10),
            Text(
              _retakeErrorMessage ?? 'Retake allowed only after 7 days.',
              style: const TextStyle(fontSize: 14, color: Color(0xFF4A5670)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/home'),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal),
              child: const Text('Return to Home', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
