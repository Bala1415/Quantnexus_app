import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/recruiter_service.dart';
import '../../../core/services/user_service.dart';
import '../../verify/presentation/verify_screen.dart';

class RecruiterSearchScreen extends ConsumerStatefulWidget {
  const RecruiterSearchScreen({super.key});

  @override
  ConsumerState<RecruiterSearchScreen> createState() => _RecruiterSearchScreenState();
}

class _RecruiterSearchScreenState extends ConsumerState<RecruiterSearchScreen> {
  final List<String> _tracks = const ['All', 'Coding', 'Data', 'Design', 'Web', 'AI', 'Content'];
  String _selectedTrack = 'All';
  int _minHours = 0;
  double _minRating = 0.0;
  String _gradYear = '';
  String _city = '';

  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _students = [];

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(recruiterServiceProvider).searchVerifiedStudents(
            track: _selectedTrack,
            minHours: _minHours,
            minRating: _minRating,
            gradYear: _gradYear,
            city: _city,
          );
      if (mounted) setState(() => _students = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openPostProjectDialog() {
    final titleCtrl = TextEditingController();
    final briefCtrl = TextEditingController();
    final bountyCtrl = TextEditingController(text: '3000');
    String track = _tracks[1];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Post Project to Student Feed'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Project Title *', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: briefCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Brief *', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                TextField(controller: bountyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Bounty (₹)', border: OutlineInputBorder())),
                const SizedBox(height: 10),
                DropdownButton<String>(
                  value: track,
                  isExpanded: true,
                  items: _tracks.where((t) => t != 'All').map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setDlg(() => track = v ?? 'Coding'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                final user = ref.read(authServiceProvider).currentUser;
                final profile = ref.read(userProfileProvider).value;
                final bountyPaise = (int.tryParse(bountyCtrl.text.trim()) ?? 3000) * 100;
                await FirebaseFirestore.instance.collection('gigs').add({
                  'clientOrgId': user?.uid ?? 'recruiter_org',
                  'clientOrgName': profile?.name ?? 'Recruiter Partner',
                  'clientType': 'Recruiter Sponsored',
                  'title': titleCtrl.text.trim(),
                  'brief': briefCtrl.text.trim(),
                  'checklist': ['Complete core deliverable', 'Submit test/demo link'],
                  'bountyPaise': bountyPaise,
                  'feePaise': (bountyPaise * 0.2).round(),
                  'gstPaise': (bountyPaise * 0.2 * 0.18).round(),
                  'track': track,
                  'effortHours': 10,
                  'duration': '5 days',
                  'state': 'FUNDED',
                  'createdAt': FieldValue.serverTimestamp(),
                });
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Project posted live to Student feed!'), backgroundColor: Color(0xFF2E7D32)),
                  );
                }
              },
              child: const Text('Publish Live'),
            ),
          ],
        ),
      ),
    );
  }

  void _openFilterSheet() {
    int tempHours = _minHours;
    double tempRating = _minRating;
    final yearCtrl = TextEditingController(text: _gradYear);
    final cityCtrl = TextEditingController(text: _city);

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
              const Text('Filter Verified Talent', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
              const SizedBox(height: 14),
              Text('Minimum verified hours: $tempHours h', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Slider(
                value: tempHours.toDouble(),
                min: 0,
                max: 60,
                divisions: 6,
                activeColor: AppColors.teal,
                onChanged: (v) => setModalState(() => tempHours = v.round()),
              ),
              Text('Minimum rating: ${tempRating.toStringAsFixed(1)} ★', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Slider(
                value: tempRating,
                min: 0,
                max: 5,
                divisions: 10,
                activeColor: AppColors.teal,
                onChanged: (v) => setModalState(() => tempRating = v),
              ),
              TextField(
                controller: yearCtrl,
                decoration: const InputDecoration(labelText: 'Graduation year (e.g. 2026)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: cityCtrl,
                decoration: const InputDecoration(labelText: 'City (e.g. Chennai)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _minHours = tempHours;
                      _minRating = tempRating;
                      _gradYear = yearCtrl.text.trim();
                      _city = cityCtrl.text.trim();
                    });
                    Navigator.pop(ctx);
                    _loadStudents();
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
                  child: const Text('Apply Filters', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openStudentDetailSheet(Map<String, dynamic> student) {
    final badges = (student['badges'] as List<dynamic>?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [];
    final hours = student['verifiedHours'] ?? 0;
    final projects = student['projectCount'] ?? 0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(student['name']?.toString() ?? 'Student', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
              const SizedBox(height: 4),
              Text('${student['college']} · ${student['department']} · ${student['gradYear']}', style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(12)),
                child: Text(
                  'Passport Summary: $hours/40 verified hours · $projects/4 approved projects · Certificate ${(hours >= 40 && projects >= 4) ? "Eligible" : "In Progress"}',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A)),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Verified Badges & Evidence', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
              const SizedBox(height: 8),
              if (badges.isEmpty)
                const Text('No paid badges issued yet.', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)))
              else
                ...badges.map((b) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b['gigTitle']?.toString() ?? 'Sprint', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          Text('${b['category']} · ${b['effortHours']} h · ★ ${b['clientRating']}/5', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                          if ((b['evidenceLinks'] as List?)?.isNotEmpty == true)
                            Text('Evidence: ${(b['evidenceLinks'] as List).join(', ')}', style: const TextStyle(fontSize: 11, color: AppColors.teal)),
                        ],
                      ),
                    )),
              const SizedBox(height: 12),
              const Text('Note: Direct phone & email hidden. Use Pipeline to send an in-app interview request.', style: TextStyle(fontSize: 11, color: Color(0xFF8A94A6))),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pipelineAsync = ref.watch(recruiterPipelineProvider);
    final shortlistedIds = (pipelineAsync.value ?? []).map((e) => e['studentUid']?.toString() ?? '').toSet();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Talent Search', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0E2F5A))),
                      Text('Only paid, approved work counts', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
                    ],
                  ),
                ),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _openPostProjectDialog,
                      icon: const Icon(Icons.add, size: 18, color: AppColors.teal),
                      label: const Text('Post', style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.teal)),
                    ),
                    const SizedBox(width: 6),
                    OutlinedButton.icon(
                      onPressed: _openFilterSheet,
                      icon: const Icon(Icons.tune, size: 18, color: AppColors.teal),
                      label: const Text('Filters', style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.teal)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _tracks.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final t = _tracks[idx];
                  final sel = t == _selectedTrack;
                  return ChoiceChip(
                    label: Text(t),
                    selected: sel,
                    selectedColor: AppColors.teal,
                    labelStyle: TextStyle(color: sel ? Colors.white : const Color(0xFF0E2F5A), fontWeight: FontWeight.bold),
                    onSelected: (_) {
                      setState(() => _selectedTrack = t);
                      _loadStudents();
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            if (_loading)
              const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: AppColors.teal)))
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFFDE8E1), borderRadius: BorderRadius.circular(12)),
                child: Text(_error!, style: const TextStyle(color: Color(0xFFA3360D), fontWeight: FontWeight.w600)),
              )
            else if (_students.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                child: const Text('No verified students match these filters yet.'),
              )
            else
              ..._students.map((s) {
                final suid = s['uid']?.toString() ?? '';
                final isShortlisted = shortlistedIds.contains(suid);
                final topSkills = (s['topSkills'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];

                return InkWell(
                  onTap: () => _openStudentDetailSheet(s),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(s['name']?.toString() ?? 'Fellow', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: const Color(0xFFEEF7EF), borderRadius: BorderRadius.circular(12)),
                              child: Text('SkillTrace ${s['skillScore']}/100', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('${s['college']} · ${s['department']} · ${s['gradYear']}', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                        const SizedBox(height: 6),
                        Text(
                          '${s['verifiedHours']} verified hours · ${s['projectCount']} projects · ★ ${(s['ratingAvg'] as num).toStringAsFixed(1)}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A)),
                        ),
                        if (topSkills.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            children: topSkills
                                .map((sk) => Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(6)),
                                      child: Text(sk, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.teal)),
                                    ))
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              await ref.read(recruiterServiceProvider).managePipeline(studentUid: suid, stage: 'SHORTLISTED');
                            },
                            icon: Icon(isShortlisted ? Icons.bookmark : Icons.bookmark_border, size: 18, color: AppColors.teal),
                            label: Text(isShortlisted ? 'Shortlisted' : 'Shortlist', style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.teal)),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class RecruiterVerifyScreen extends StatelessWidget {
  const RecruiterVerifyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const VerifyScreen();
  }
}

class RecruiterPipelineScreen extends ConsumerStatefulWidget {
  const RecruiterPipelineScreen({super.key});

  @override
  ConsumerState<RecruiterPipelineScreen> createState() => _RecruiterPipelineScreenState();
}

class _RecruiterPipelineScreenState extends ConsumerState<RecruiterPipelineScreen> {
  bool _exporting = false;

  @override
  Widget build(BuildContext context) {
    final pipeAsync = ref.watch(recruiterPipelineProvider);
    final items = pipeAsync.value ?? [];

    final shortlisted = items.where((i) => i['stage'] == 'SHORTLISTED').toList();
    final interviewed = items.where((i) => i['stage'] == 'INTERVIEW_REQUESTED').toList();
    final offers = items.where((i) => i['stage'] == 'OFFER_MADE' || i['stage'] == 'HIRED').toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Hiring Pipeline', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0E2F5A))),
                      Text('Move verified fellows from shortlist to full-time offer', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _exporting
                      ? null
                      : () async {
                          setState(() => _exporting = true);
                          try {
                            await ref.read(recruiterServiceProvider).exportPipelineCsv();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('CSV exported & emailed (no phone/email included).'), backgroundColor: AppColors.teal),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _exporting = false);
                          }
                        },
                  icon: const Icon(Icons.download, size: 18, color: AppColors.teal),
                  label: Text(_exporting ? 'Exporting...' : 'Export CSV', style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.teal)),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildStageSection('Shortlisted (${shortlisted.length})', shortlisted, 'Request interview', 'INTERVIEW_REQUESTED'),
            const SizedBox(height: 16),
            _buildStageSection('Interview requested (${interviewed.length})', interviewed, 'Make offer', 'OFFER_MADE'),
            const SizedBox(height: 16),
            _buildStageSection('Offer made (${offers.length})', offers, 'Mark hired (conversion)', 'HIRED'),
          ],
        ),
      ),
    );
  }

  Widget _buildStageSection(String title, List<Map<String, dynamic>> list, String actionLabel, String nextStage) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
          const SizedBox(height: 10),
          if (list.isEmpty)
            const Text('No candidates in this stage.', style: TextStyle(fontSize: 12, color: Color(0xFF8A94A6)))
          else
            ...list.map((c) {
              final suid = c['studentUid']?.toString() ?? '';
              final isHired = c['stage'] == 'HIRED';
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF7FAFC), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c['name']?.toString() ?? 'Fellow', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          Text('${c['college']} · ${c['track']}', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      onPressed: isHired
                          ? null
                          : () => ref.read(recruiterServiceProvider).managePipeline(studentUid: suid, stage: nextStage),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
                      child: Text(isHired ? 'Hired' : actionLabel, style: const TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
