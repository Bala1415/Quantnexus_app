import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../../core/services/admin_service.dart';

class AdminStudentProfileScreen extends ConsumerStatefulWidget {
  final String studentUid;
  final Map<String, dynamic> initialStudent;

  const AdminStudentProfileScreen({
    super.key,
    required this.studentUid,
    required this.initialStudent,
  });

  @override
  ConsumerState<AdminStudentProfileScreen> createState() => _AdminStudentProfileScreenState();
}

class _AdminStudentProfileScreenState extends ConsumerState<AdminStudentProfileScreen> {
  bool _savingAction = false;

  String _str(dynamic val, [String fallback = '—']) {
    if (val == null) return fallback;
    final s = val.toString().trim();
    return s.isEmpty ? fallback : s;
  }

  String _formatDate(dynamic ts) {
    if (ts is Timestamp) {
      final d = ts.toDate();
      final m = d.month.toString().padLeft(2, '0');
      final day = d.day.toString().padLeft(2, '0');
      return '${d.year}-$m-$day';
    }
    return '—';
  }

  Future<void> _toggleKyc(String currentKyc) async {
    final nextKyc = currentKyc == 'VERIFIED' ? 'PENDING' : 'VERIFIED';
    setState(() => _savingAction = true);
    try {
      await ref.read(adminServiceProvider).updateStudentAdminStatus(
            widget.studentUid,
            kycStatus: nextKyc,
          );
      ref.invalidate(adminStudentDetailProvider(widget.studentUid));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('KYC status updated to $nextKyc'),
            backgroundColor: AppColors.teal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update KYC: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _savingAction = false);
    }
  }

  Future<void> _toggleHold(bool currentlyHeld) async {
    String? reason;
    if (!currentlyHeld) {
      final ctrl = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Place Temporary Account Hold'),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Reason for hold',
              hintText: 'e.g. Verification check pending',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(
                ctx,
                ctrl.text.trim().isEmpty ? 'Flagged by QuantNexs staff' : ctrl.text.trim(),
              ),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB91C1C), foregroundColor: Colors.white),
              child: const Text('Place Hold'),
            ),
          ],
        ),
      );
      if (reason == null) return;
    }

    setState(() => _savingAction = true);
    try {
      await ref.read(adminServiceProvider).updateStudentAdminStatus(
            widget.studentUid,
            accountHold: !currentlyHeld,
            holdReason: reason,
          );
      ref.invalidate(adminStudentDetailProvider(widget.studentUid));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(!currentlyHeld ? 'Account hold placed.' : 'Account hold cleared.'),
            backgroundColor: !currentlyHeld ? const Color(0xFFD97706) : AppColors.teal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update hold: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _savingAction = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(adminStudentDetailProvider(widget.studentUid));
    final data = detailAsync.value;
    final student = (data?['student'] as Map<String, dynamic>?) ?? widget.initialStudent;
    final attempts = (data?['attempts'] as List<Map<String, dynamic>>?) ?? const [];
    final gigs = (data?['gigs'] as List<Map<String, dynamic>>?) ?? const [];
    final applications = (data?['applications'] as List<Map<String, dynamic>>?) ?? const [];
    final credentials = (data?['credentials'] as List<Map<String, dynamic>>?) ?? const [];

    final name = _str(student['name'], 'Student');
    final initials = name
        .split(' ')
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    final passed = student['hasPassedSkillTrace'] == true;
    final skillScore = (student['skillScore'] as num?)?.toInt() ?? 0;
    final level = (student['level'] as num?)?.toInt() ?? 1;
    final track = _str(student['track'], 'Not Assessed');
    final isPremium = student['isPremium'] == true || student['studentPlan'] == 'premium';
    final kycStatus = _str(student['kycStatus'], 'PENDING');
    final accountHold = student['accountHold'] == true;
    final holdReason = student['holdReason']?.toString();

    final verifiedHours = (student['verifiedHours'] as num?)?.toInt() ?? 0;
    final ratingAvg = (student['ratingAvg'] as num?)?.toDouble() ?? 0.0;
    final ratingCount = (student['ratingCount'] as num?)?.toInt() ?? 0;
    final onTimePct = (((student['onTimeRate'] as num?)?.toDouble() ?? 1.0) * 100).round();
    final activeGigCount = (student['activeGigCount'] as num?)?.toInt() ?? 0;
    final examWeeks = (student['examWeeks'] as List?)?.map((e) => e.toString()).toList() ?? const [];
    final skills = (student['skills'] as List?)?.map((e) => e.toString()).toList() ?? const [];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0E2F5A),
        foregroundColor: Colors.white,
        title: const Text('Student Profile (Staff View)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh profile',
            onPressed: () => ref.invalidate(adminStudentDetailProvider(widget.studentUid)),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Header Identity Card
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
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.teal,
                          child: Text(
                            initials.isEmpty ? 'S' : initials,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_str(student['collegeId'])} · ${_str(student['department'])}',
                                style: const TextStyle(fontSize: 13, color: Color(0xFFEAF4F8)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Track: $track',
                                style: const TextStyle(fontSize: 12, color: Color(0xFFA7F3D0), fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _statusPill(
                          passed ? 'SkillTrace Passed ($skillScore/100 · L$level)' : 'SkillTrace Pending',
                          passed ? const Color(0xFF065F46) : const Color(0xFF92400E),
                          passed ? const Color(0xFFD1FAE5) : const Color(0xFFFEF3C7),
                        ),
                        _statusPill(
                          isPremium ? 'Premium Plan' : 'Free Plan',
                          const Color(0xFF1E3A8A),
                          const Color(0xFFDBEAFE),
                        ),
                        _statusPill(
                          'KYC: $kycStatus',
                          kycStatus == 'VERIFIED' ? const Color(0xFF065F46) : const Color(0xFF475569),
                          kycStatus == 'VERIFIED' ? const Color(0xFFD1FAE5) : const Color(0xFFF1F5F9),
                        ),
                        if (accountHold)
                          _statusPill(
                            'ON HOLD',
                            const Color(0xFF991B1B),
                            const Color(0xFFFEE2E2),
                          ),
                      ],
                    ),
                    if (accountHold && holdReason != null && holdReason.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Hold reason: $holdReason',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B), fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (detailAsync.isLoading) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(color: AppColors.teal),
              ],

              const SizedBox(height: 16),

              // 2. Staff Quick Actions
              _sectionCard(
                title: 'Staff Controls',
                icon: Icons.admin_panel_settings_outlined,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _savingAction ? null : () => _toggleKyc(kycStatus),
                        icon: Icon(
                          kycStatus == 'VERIFIED' ? Icons.verified_user : Icons.verified_outlined,
                          size: 18,
                          color: AppColors.teal,
                        ),
                        label: Text(
                          kycStatus == 'VERIFIED' ? 'Reset KYC' : 'Verify KYC',
                          style: const TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _savingAction ? null : () => _toggleHold(accountHold),
                        icon: Icon(
                          accountHold ? Icons.lock_open : Icons.pause_circle_outline,
                          size: 18,
                          color: accountHold ? AppColors.teal : const Color(0xFFB91C1C),
                        ),
                        label: Text(
                          accountHold ? 'Clear Hold' : 'Place Hold',
                          style: TextStyle(
                            color: accountHold ? AppColors.teal : const Color(0xFFB91C1C),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 3. Personal & Academic Details
              _sectionCard(
                title: 'Personal & Academic Information',
                icon: Icons.person_outline,
                child: Column(
                  children: [
                    _kvRow('Email', _str(student['email'])),
                    _kvRow('Phone', _str(student['phone'])),
                    _kvRow('College / University', _str(student['collegeId'])),
                    _kvRow('Department', _str(student['department'])),
                    _kvRow('Current Year', _str(student['year'])),
                    _kvRow('Graduation Year', _str(student['gradYear'])),
                    _kvRow('Date of Birth', _str(student['dob'])),
                    _kvRow('City', _str(student['city'])),
                    _kvRow('Joined Date', _formatDate(student['createdAt'])),
                    _kvRow('Student UID', widget.studentUid),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 4. Performance, Wallet & Availability Metrics
              _sectionCard(
                title: 'Performance, Payouts & Availability',
                icon: Icons.analytics_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kvRow('Verified Hours', '$verifiedHours hrs'),
                    _kvRow('SkillTrace Score', '$skillScore / 100 (Level $level)'),
                    _kvRow('Client Rating', ratingCount > 0 ? '${ratingAvg.toStringAsFixed(1)} ★ ($ratingCount reviews)' : 'No ratings yet'),
                    _kvRow('On-Time Delivery Rate', '$onTimePct%'),
                    _kvRow('Active Projects', '$activeGigCount'),
                    _kvRow('Availability', '${student['freeHoursPerWeek'] ?? 15} hrs / week'),
                    _kvRow('UPI Verified', student['upiVerified'] == true ? 'Yes' : 'No'),
                    _kvRow('Payout UPI VPA', _str(student['upiVpa'])),
                    _kvRow('Recruiter Search', student['hideFromRecruiterSearch'] == true ? 'Hidden by student' : 'Visible'),
                    if (examWeeks.isNotEmpty) _kvRow('Exam Weeks', examWeeks.join(', ')),
                    if (skills.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text('Skills', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF4A5670))),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: skills
                            .map((sk) => Chip(
                                  label: Text(sk, style: const TextStyle(fontSize: 11, color: AppColors.teal)),
                                  backgroundColor: AppColors.lightBlue,
                                  visualDensity: VisualDensity.compact,
                                ))
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 5. SkillTrace Attempts
              _sectionCard(
                title: 'SkillTrace Assessment History (${attempts.length})',
                icon: Icons.verified_outlined,
                child: attempts.isEmpty
                    ? const Text('No SkillTrace attempts recorded yet.', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)))
                    : Column(
                        children: attempts.map((a) {
                          final aPassed = a['passed'] == true;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(10),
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
                                        _str(a['track'], 'SkillTrace'),
                                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0E2F5A)),
                                      ),
                                    ),
                                    _statusPill(
                                      aPassed ? 'PASSED (${a['score'] ?? 0}/100)' : 'FAILED (${a['score'] ?? 0}/100)',
                                      aPassed ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                                      aPassed ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Aptitude: ${a['aptitudePts'] ?? 0}/40 · Task: ${a['taskPts'] ?? 0}/30 · Interview: ${a['interviewPts'] ?? 0}/30 · Date: ${_formatDate(a['createdAt'])}',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                                ),
                                if (a['aiAnalysis'] != null && a['aiAnalysis'].toString().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'AI Notes: ${a['aiAnalysis']}',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF0E2F5A), fontStyle: FontStyle.italic),
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),

              const SizedBox(height: 14),

              // 6. Projects & Applications
              _sectionCard(
                title: 'Projects & Applications (${gigs.length} active · ${applications.length} applied)',
                icon: Icons.work_outline,
                child: (gigs.isEmpty && applications.isEmpty)
                    ? const Text('No assigned projects or applications yet.', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...gigs.map((g) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                leading: const Icon(Icons.assignment_turned_in, color: AppColors.teal, size: 20),
                                title: Text(_str(g['title'], 'Project'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                subtitle: Text(
                                  '${_str(g['companyName'] ?? g['clientName'], 'Partner Company')} · ₹${((g['bountyPaise'] as num?)?.toInt() ?? 0) ~/ 100}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                trailing: Text(
                                  _str(g['state'], 'IN_PROGRESS'),
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.teal),
                                ),
                              )),
                          if (applications.isNotEmpty) ...[
                            const Divider(height: 16),
                            const Text('Applications', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                            const SizedBox(height: 4),
                            ...applications.map((app) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Text(
                                    '• Gig ${_str(app['gigId'])} — Status: ${_str(app['status'], 'APPLIED')}',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                                  ),
                                )),
                          ],
                        ],
                      ),
              ),

              const SizedBox(height: 14),

              // 7. Credentials & Sprint Badges
              _sectionCard(
                title: 'Earned Badges & Certificates (${credentials.length})',
                icon: Icons.workspace_premium_outlined,
                child: credentials.isEmpty
                    ? const Text('No badges or certificates issued yet.', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)))
                    : Column(
                        children: credentials.map((c) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              leading: const Icon(Icons.military_tech, color: AppColors.teal),
                              title: Text(_str(c['gigTitle'] ?? c['type'], 'Credential'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              subtitle: Text('ID: ${_str(c['id'])} · ${_str(c['category'] ?? c['type'])}'),
                              trailing: Text(
                                _str(c['status'], 'VALID').toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _str(c['status']) == 'revoked' ? Colors.red : AppColors.teal,
                                ),
                              ),
                            )).toList(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required IconData icon, required Widget child}) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: const Color(0xFF0E2F5A)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            child,
          ],
        ),
      ),
    );
  }

  Widget _kvRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670), fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13, color: Color(0xFF0E2F5A), fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill(String text, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg)),
    );
  }
}
