import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';
import '../../../core/services/admin_service.dart';
import 'admin_student_profile_screen.dart';

class AdminHomeScreen extends ConsumerStatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  ConsumerState<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends ConsumerState<AdminHomeScreen> {
  static const List<String> _allRoles = ['super_admin', 'operations', 'quality', 'finance', 'certificates', 'support'];
  String? _activeRole;
  Map<String, dynamic>? _kpis;
  String _studentQuery = '';
  String _studentStatusFilter = 'All';
  String? _opsOutcome;

  static const Map<String, String> _playbooks = {
    'super_admin': 'Approve every staff account and role; review KPIs weekly; rotate signing keys quarterly; actions above ₹5,000 need a second approver.',
    'operations': 'Act on every red project within 2 hours; check amber nudges were read; concierge-match funded projects unmatched after 24 hours; extensions at most 48 hours and always tell the company.',
    'quality': 'Decide Tier 2 disputes within 72 hours against the written checklist only; audit a random 5% of gate-passed submissions; block plagiarism above 30% with a warning; write a reason for every override.',
    'finance': 'Check nightly reconciliation by 10 am; mismatches freeze releases; refunds above ₹5,000 need two approvers; retry failed payouts only after the student re-verifies; file TDS and GST on time.',
    'certificates': 'Approve only with 40+ hours, 4+ projects and no open disputes; hold recent partial-release cases; revoke only on proven fraud with a reason; never issue on request or for payment.',
    'support': 'First reply within 4 hours; payment issues to Finance, deadline issues to Operations; never ask for OTPs or passwords; temporary holds only for suspected fraud.',
  };

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final stats = await ref.read(adminServiceProvider).getDashboardStats();
      if (mounted) setState(() => _kpis = stats);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final userProfile = ref.watch(userProfileProvider).value;
    final staffRole = userProfile?.staffRole;

    if (staffRole == null || staffRole.isEmpty) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 48, color: Color(0xFFA3360D)),
                const SizedBox(height: 12),
                const Text('Staff Custom Claim Required', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                const SizedBox(height: 8),
                const Text('Only QuantNexs staff with a Firebase custom claim can access /admin.', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.read(authServiceProvider).signOut(),
                  child: const Text('Sign out'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentRole = _activeRole ?? staffRole;
    final availableRoles = staffRole == 'super_admin' ? _allRoles : [staffRole];
    final canExportStudents = currentRole == 'super_admin' || currentRole == 'operations';

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Navy Header Block
              Container(
                color: const Color(0xFF0E2F5A),
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'QuantNexs Admin Console',
                            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Colors.white),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () => ref.read(authServiceProvider).signOut(),
                          icon: const Icon(Icons.logout, size: 17, color: Colors.white),
                          label: const Text('Sign out', style: TextStyle(color: Colors.white)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Signed in as ${userProfile?.name ?? 'Staff'} ($staffRole)',
                      style: const TextStyle(fontSize: 13, color: Color(0xFFEAF4F8)),
                    ),
                    if (availableRoles.length > 1) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: availableRoles.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final r = availableRoles[idx];
                            final sel = r == currentRole;
                            return ChoiceChip(
                              label: Text(r),
                              selected: sel,
                              showCheckmark: false,
                              selectedColor: AppColors.teal,
                              backgroundColor: const Color(0xFF1A4273),
                              side: BorderSide(color: sel ? AppColors.teal : Colors.white30),
                              labelStyle: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: sel ? FontWeight.bold : FontWeight.w500,
                              ),
                              onSelected: (_) => setState(() => _activeRole = r),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Collapsible Playbook Card
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppColors.border)),
                      child: ExpansionTile(
                        initiallyExpanded: true,
                        leading: const Icon(Icons.menu_book, color: AppColors.teal),
                        title: Text('Your playbook: $currentRole', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            child: Text(_playbooks[currentRole] ?? '', style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670), height: 1.45)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Role-specific workspace
                    if (currentRole == 'super_admin') _buildSuperAdminSection(),
                    if (currentRole == 'operations') _buildOperationsSection(),
                    if (currentRole == 'quality') _buildQualitySection(),
                    if (currentRole == 'finance') _buildFinanceSection(),
                    if (currentRole == 'certificates') _buildCertificatesSection(),
                    if (currentRole == 'support') _buildSupportSection(),

                    const SizedBox(height: 20),
                    // 2b. Live Company <-> Student Project Sync
                    _buildProjectAssignmentsSync(),

                    const SizedBox(height: 20),
                    // 3. Students Directory (viewable by all staff, CSV export limited to super_admin & operations)
                    _buildStudentsDirectory(canExportStudents),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuperAdminSection() {
    final gmv = ((_kpis?['gmvPaise'] as num?)?.toInt() ?? 0) ~/ 100;
    final rev = ((_kpis?['takeRevenuePaise'] as num?)?.toInt() ?? 0) ~/ 100;
    final approved = _kpis?['projectsApproved'] ?? 0;
    final disputeRate = _kpis?['disputeRatePct'] ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Platform KPIs & Engine Health', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            _kpiCard('GMV this month', '₹$gmv'),
            _kpiCard('Take revenue', '₹$rev'),
            _kpiCard('Projects approved', '$approved'),
            _kpiCard('Dispute rate', '$disputeRate%'),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _showInviteStaffDialog,
                icon: const Icon(Icons.person_add),
                label: const Text('Add / Invite Admin'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildStaffRequestsAndTeamCard(),
      ],
    );
  }

  Widget _buildStaffRequestsAndTeamCard() {
    final staffUsers = ref.watch(adminStaffUsersStreamProvider).value ?? [];
    final staffInvites = ref.watch(adminStaffInvitesStreamProvider).value ?? [];

    final pending = staffUsers.where((u) => u['staffRole'] == null || u['status'] == 'PENDING_STAFF_APPROVAL').toList();
    final approved = staffUsers.where((u) => u['staffRole'] != null && u['status'] != 'PENDING_STAFF_APPROVAL').toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Staff Requests & Admin Team', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
              if (pending.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: const Color(0xFFFFF4DB), borderRadius: BorderRadius.circular(10)),
                  child: Text('${pending.length} pending', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF8A5A00))),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (pending.isEmpty)
            const Text('No pending admin signup requests.', style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)))
          else
            ...pending.map((req) {
              final uid = req['uid']?.toString() ?? '';
              final name = req['name']?.toString() ?? 'Staff Applicant';
              final email = req['email']?.toString() ?? req['phone']?.toString() ?? uid;
              String chosenRole = 'operations';

              return StatefulBuilder(
                builder: (ctx, setRow) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBF2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFF2A33A)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$name ($email)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0E2F5A))),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButton<String>(
                              value: chosenRole,
                              isExpanded: true,
                              isDense: true,
                              items: _allRoles.map((r) => DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(fontSize: 12)))).toList(),
                              onChanged: (v) => setRow(() => chosenRole = v ?? 'operations'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () async {
                              await ref.read(adminServiceProvider).setStaffRole(uid, chosenRole);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Approved $name as $chosenRole'), backgroundColor: const Color(0xFF2E7D32)),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12)),
                            child: const Text('Approve', style: TextStyle(fontSize: 12)),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: () async {
                              await ref.read(adminServiceProvider).rejectStaffRequest(uid);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Rejected $name'), backgroundColor: const Color(0xFFA3360D)),
                                );
                              }
                            },
                            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFA3360D), side: const BorderSide(color: Color(0xFFA3360D)), padding: const EdgeInsets.symmetric(horizontal: 10)),
                            child: const Text('Reject', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          if (approved.isNotEmpty || staffInvites.isNotEmpty) ...[
            const Divider(height: 20),
            const Text('Active & Invited Admins', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
            const SizedBox(height: 6),
            ...approved.map((a) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text('${a['name'] ?? a['email'] ?? a['uid']}', style: const TextStyle(fontSize: 12))),
                      Text('${a['staffRole']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.teal)),
                    ],
                  ),
                )),
            ...staffInvites.map((inv) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text('${inv['email']} (Invited)', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)))),
                      Text('${inv['staffRole']}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.teal)),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildOperationsSection() {
    final riskAsync = ref.watch(adminRiskGigsProvider);
    final risks = riskAsync.value ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Sprint Risk Board', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        if (_opsOutcome != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(8)),
            child: Text(_opsOutcome!, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.teal)),
          ),
        ],
        const SizedBox(height: 10),
        if (risks.isEmpty)
          const Text('No active risk alerts.', style: TextStyle(color: Color(0xFF4A5670)))
        else
          ...risks.map((r) {
            final gigId = r['gigId']?.toString() ?? '';
            final band = r['band']?.toString() ?? 'green';
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gig $gigId · Band: ${band.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: () async {
                          final msg = await ref.read(adminServiceProvider).operationsAction(gigId, 'nudge');
                          setState(() => _opsOutcome = msg);
                        },
                        child: const Text('Nudge'),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          final msg = await ref.read(adminServiceProvider).operationsAction(gigId, 'extend_24h');
                          setState(() => _opsOutcome = msg);
                        },
                        child: const Text('Extend 24h'),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          final msg = await ref.read(adminServiceProvider).operationsAction(gigId, 'reassign');
                          setState(() => _opsOutcome = msg);
                        },
                        child: const Text('Reassign'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildQualitySection() {
    final disputes = ref.watch(adminDisputesStreamProvider).value ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Disputes & Quality Queue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        const SizedBox(height: 10),
        if (disputes.isEmpty)
          const Text('No open disputes in queue.', style: TextStyle(color: Color(0xFF4A5670)))
        else
          ...disputes.map((d) {
            final id = d['id']?.toString() ?? '';
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dispute $id · Status: ${d['status']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(d['neutralCaseSummary']?.toString() ?? d['reason']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                  if (d['status'] == 'OPEN') ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        ElevatedButton(onPressed: () => ref.read(adminServiceProvider).decideDispute(id, 'full_release', 'Staff resolved'), child: const Text('Full release')),
                        OutlinedButton(onPressed: () => ref.read(adminServiceProvider).decideDispute(id, '75_25', '75/25 split'), child: const Text('75/25')),
                        OutlinedButton(onPressed: () => ref.read(adminServiceProvider).decideDispute(id, '50_50', '50/50 split'), child: const Text('50/50')),
                        OutlinedButton(onPressed: () => ref.read(adminServiceProvider).decideDispute(id, 'refund', 'Refunded'), child: const Text('Refund')),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildFinanceSection() {
    final tickets = (ref.watch(adminTicketsStreamProvider).value ?? []).where((t) => (t['type']?.toString() ?? '').contains('FINANCE')).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Reconciliation & Payout Queue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        const SizedBox(height: 10),
        if (tickets.isEmpty)
          const Text('Nightly reconciliation clean. 0 mismatches.', style: TextStyle(color: Color(0xFF2E7D32), fontWeight: FontWeight.w600))
        else
          ...tickets.map((t) => ListTile(
                tileColor: Colors.white,
                title: Text(t['type']?.toString() ?? 'Finance Alert'),
                subtitle: Text('Gig: ${t['gigId']} · ${t['reason'] ?? ''}'),
                trailing: TextButton(
                  onPressed: () => ref.read(adminServiceProvider).financeAction('mark_reconcile_resolved', targetId: t['id']?.toString()),
                  child: const Text('Mark resolved'),
                ),
              )),
      ],
    );
  }

  Widget _buildCertificatesSection() {
    final queue = ref.watch(adminCertQueueProvider).value ?? [];
    final creds = ref.watch(adminCredentialsStreamProvider).value ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Certificate Approval Queue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        const SizedBox(height: 8),
        if (queue.isEmpty)
          const Text('No students pending certificate approval.', style: TextStyle(color: Color(0xFF4A5670)))
        else
          ...queue.map((q) => ListTile(
                tileColor: Colors.white,
                title: Text('Student ${q['studentUid']}'),
                subtitle: Text('${q['verifiedHours']}h · ${q['projectCount']} projects · ${q['status']}'),
                trailing: ElevatedButton(
                  onPressed: q['status'] == 'ISSUED' ? null : () => ref.read(adminServiceProvider).approveCertificate(q['studentUid'].toString()),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
                  child: Text(q['status'] == 'ISSUED' ? 'Issued' : 'Approve & sign'),
                ),
              )),
        const SizedBox(height: 14),
        Text('Issued & Revoked (${creds.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ...creds.take(5).map((c) => ListTile(
              title: Text('${c['id']} · ${c['studentName']}'),
              subtitle: Text('${c['type']} · Status: ${c['status']}'),
              trailing: c['status'] == 'REVOKED'
                  ? null
                  : TextButton(
                      onPressed: () => ref.read(adminServiceProvider).revokeCredential(c['id'].toString(), 'Proven fraud audit'),
                      child: const Text('Revoke', style: TextStyle(color: Color(0xFFA3360D))),
                    ),
            )),
      ],
    );
  }

  Widget _buildSupportSection() {
    final tickets = ref.watch(adminTicketsStreamProvider).value ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Support Tickets & Holds', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
        const SizedBox(height: 8),
        if (tickets.isEmpty)
          const Text('No open support tickets.', style: TextStyle(color: Color(0xFF4A5670)))
        else
          ...tickets.map((t) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${t['type'] ?? 'Ticket'} · ${t['status']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(t['reason']?.toString() ?? '', style: const TextStyle(fontSize: 12)),
                    Row(
                      children: [
                        TextButton(onPressed: () => ref.read(adminServiceProvider).supportAction('reply_resolve', ticketId: t['id']?.toString()), child: const Text('Reply & resolve')),
                        TextButton(onPressed: () => ref.read(adminServiceProvider).supportAction('escalate', ticketId: t['id']?.toString()), child: const Text('Escalate')),
                      ],
                    ),
                  ],
                ),
              )),
      ],
    );
  }

  Widget _buildProjectAssignmentsSync() {
    final gigs = ref.watch(adminAllGigsStreamProvider).value ?? [];
    final apps = ref.watch(adminAllApplicationsStreamProvider).value ?? [];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Project Sync (Company ↔ Student)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
          ),
          const SizedBox(height: 4),
          const Text(
            'Real-time view of every posted project, committed student, and pending applications.',
            style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
          ),
          const SizedBox(height: 12),
          if (gigs.isEmpty && apps.isEmpty)
            const Text('No synced projects or applications yet.', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)))
          else ...[
            ...gigs.take(15).map((g) {
              final title = g['title']?.toString() ?? 'Project';
              final company = g['clientOrgName']?.toString() ?? 'Partner Company';
              final student = (g['resolvedStudentName']?.toString().isNotEmpty == true)
                  ? g['resolvedStudentName'].toString()
                  : (g['studentUid']?.toString() ?? 'Unassigned (Open)');
              final state = g['state']?.toString() ?? 'FUNDED';
              final bounty = ((g['bountyPaise'] as num?)?.toInt() ?? 0) ~/ 100;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0E2F5A))),
                          const SizedBox(height: 3),
                          Text('Company: $company · ₹$bounty', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                          Text('Student: $student', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.teal)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(8)),
                      child: Text(state, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.teal)),
                    ),
                  ],
                ),
              );
            }),
            if (apps.isNotEmpty) ...[
              const Divider(height: 20),
              Text('Recent Applications (${apps.length})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
              const SizedBox(height: 6),
              ...apps.take(8).map((a) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• ${a['studentUid']} → Gig ${a['gigId']} (${a['status'] ?? 'APPLIED'})',
                      style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                    ),
                  )),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildStudentsDirectory(bool canExport) {
    final allStudents = ref.watch(adminStudentsStreamProvider).value ?? [];
    final students = allStudents.where((s) {
      if (_studentStatusFilter == 'Passed' && s['hasPassedSkillTrace'] != true) return false;
      if (_studentStatusFilter == 'Pending' && s['hasPassedSkillTrace'] == true) return false;
      if (_studentStatusFilter == 'Premium' && s['isPremium'] != true) return false;

      if (_studentQuery.isEmpty) return true;
      final q = _studentQuery.toLowerCase();
      return (s['name']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['collegeId']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['email']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['phone']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['track']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['department']?.toString().toLowerCase().contains(q) ?? false) ||
          (s['uid']?.toString().toLowerCase().contains(q) ?? false);
    }).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Registered Students (${students.length}/${allStudents.length})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                ),
              ),
              if (canExport)
                OutlinedButton.icon(
                  onPressed: () async {
                    await ref.read(adminServiceProvider).exportStudentsCsv();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Students CSV exported & logged to audit_log.'), backgroundColor: AppColors.teal),
                      );
                    }
                  },
                  icon: const Icon(Icons.download, size: 16, color: AppColors.teal),
                  label: const Text('Export CSV', style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            onChanged: (v) => setState(() => _studentQuery = v),
            decoration: const InputDecoration(
              hintText: 'Filter by name, college, track, email or phone...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Passed', 'Pending', 'Premium'].map((filter) {
                final selected = _studentStatusFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : const Color(0xFF0E2F5A))),
                    selected: selected,
                    selectedColor: AppColors.teal,
                    onSelected: (_) => setState(() => _studentStatusFilter = filter),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          if (students.isEmpty)
            const Text('No registered students found.', style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)))
          else
            ...students.map((s) {
              final uid = s['uid']?.toString() ?? '';
              final passed = s['hasPassedSkillTrace'] == true;
              final score = (s['skillScore'] as num?)?.toInt() ?? 0;
              final track = s['track']?.toString() ?? 'Not Assessed';
              final kyc = s['kycStatus']?.toString() ?? 'PENDING';
              final hold = s['accountHold'] == true;

              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: const BorderSide(color: AppColors.border),
                ),
                child: ListTile(
                  onTap: uid.isEmpty
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AdminStudentProfileScreen(
                                studentUid: uid,
                                initialStudent: s,
                              ),
                            ),
                          );
                        },
                  leading: CircleAvatar(
                    backgroundColor: passed ? AppColors.teal : const Color(0xFFE2E8F0),
                    child: Text(
                      ((s['name']?.toString() ?? 'S').isNotEmpty ? (s['name'].toString()[0].toUpperCase()) : 'S'),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: passed ? Colors.white : const Color(0xFF0E2F5A),
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s['name']?.toString() ?? 'Student',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0E2F5A)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hold)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(6)),
                          child: const Text('HOLD', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF991B1B))),
                        ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 2),
                      Text(
                        '${s['collegeId'] ?? '-'} · ${s['department'] ?? '-'} · ${s['gradYear'] ?? '-'}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            track,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF0E2F5A)),
                          ),
                          Text(
                            passed ? '· Score $score' : '· Unverified',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: passed ? AppColors.teal : const Color(0xFFD97706)),
                          ),
                          Text(
                            '· KYC $kyc',
                            style: const TextStyle(fontSize: 11, color: Color(0xFF4A5670)),
                          ),
                        ],
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFF4A5670)),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _kpiCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF4A5670))),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0E2F5A))),
        ],
      ),
    );
  }

  void _showInviteStaffDialog() {
    final inputCtrl = TextEditingController();
    String selected = 'operations';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Add / Invite Admin'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: inputCtrl,
                decoration: const InputDecoration(
                  labelText: 'Admin Email or User UID *',
                  hintText: 'e.g. ops@quantnexus.com',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButton<String>(
                value: selected,
                isExpanded: true,
                items: _allRoles.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
                onChanged: (v) => setDlg(() => selected = v ?? 'operations'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.teal, foregroundColor: Colors.white),
              onPressed: () async {
                final val = inputCtrl.text.trim();
                if (val.isEmpty) return;
                if (val.contains('@')) {
                  await ref.read(adminServiceProvider).inviteAdminByEmail(val, selected);
                } else {
                  await ref.read(adminServiceProvider).setStaffRole(val, selected);
                }
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Admin access ($selected) granted for $val'), backgroundColor: const Color(0xFF2E7D32)),
                  );
                }
              },
              child: const Text('Add Admin'),
            ),
          ],
        ),
      ),
    );
  }
}
