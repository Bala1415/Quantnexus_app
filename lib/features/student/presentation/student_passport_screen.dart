import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/credential_service.dart';
import '../../../core/services/gig_service.dart';
import '../../../core/services/privacy_service.dart';
import '../../../core/services/user_service.dart';

class StudentPassportWorkspaceScreen extends ConsumerWidget {
  const StudentPassportWorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credsAsync = ref.watch(studentCredentialsProvider);
    final profileAsync = ref.watch(studentProfileStreamProvider);
    final userProfile = ref.watch(userProfileProvider).value;
    final localPass = ref.watch(localPassedSkillTraceProvider);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';

    final studentName = userProfile?.name ?? 'TaskPulse Fellow';
    final studentEmail = userProfile?.email ?? '';
    final college = userProfile?.collegeId ?? 'Partner College';
    final department = (profileAsync.value?['department'] as String?) ?? 'Engineering';
    final gradYear = userProfile?.gradYear ?? '2026';
    final track = (profileAsync.value?['track'] as String?) ?? (localPass?['track'] as String?) ?? 'Coding and APIs';
    final skillScore = (profileAsync.value?['skillScore'] as num?)?.toInt() ?? (localPass?['score'] as num?)?.toInt() ?? 0;
    final kycStatus = profileAsync.value?['pennyDropVerified'] == true ? 'VERIFIED' : 'PENDING';

    final creds = credsAsync.value ?? [];
    final badges = creds.where((c) => c['type'] == 'SPRINT_BADGE' && c['status'] != 'REVOKED').toList();
    final certificates = creds.where((c) => c['type'] == 'MICRO_INTERNSHIP_CERTIFICATE' && c['status'] != 'REVOKED').toList();

    final totalHours = badges.fold<int>(0, (sum, b) => sum + ((b['effortHours'] as num?)?.toInt() ?? 0));
    final projectCount = badges.length;
    final progress = (totalHours / 40.0).clamp(0.0, 1.0);

    final hideEarnings = profileAsync.value?['hideEarnings'] == true;
    final hideClientNames = profileAsync.value?['hideClientNames'] == true;
    final hideFromSearch = profileAsync.value?['hideFromRecruiterSearch'] == true;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FA),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Talent Passport',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF0E2F5A)),
            ),
            const SizedBox(height: 4),
            const Text(
              'Cryptographically signed Sprint Badges & Micro-Internship Certificate',
              style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
            ),
            const SizedBox(height: 18),

            // Student Profile Dashboard Card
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
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.lightBlue,
                        child: Text(
                          studentName.isNotEmpty ? studentName[0].toUpperCase() : 'S',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.teal),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(studentName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                            if (studentEmail.isNotEmpty)
                              Text(studentEmail, style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: const Color(0xFFEEF7EF), borderRadius: BorderRadius.circular(12)),
                        child: Text('Score: $skillScore/100', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32))),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  Text('College: $college', style: const TextStyle(fontSize: 13, color: Color(0xFF0E2F5A))),
                  const SizedBox(height: 4),
                  Text('Department: $department · Class of $gradYear', style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
                  const SizedBox(height: 4),
                  Text('Primary Track: $track · KYC: $kycStatus', style: const TextStyle(fontSize: 13, color: Color(0xFF4A5670))),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => context.go('/skilltrace'),
                      icon: const Icon(Icons.upgrade, size: 18, color: AppColors.teal),
                      label: const Text('Upgrade Score / Switch Domain (SkillTrace AI)', style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold, fontSize: 12)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.teal),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Certificate Progress Card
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
                  Row(
                    children: [
                      Image.asset(
                        'assets/brand/quantnexs-logo.png',
                        height: 24,
                        errorBuilder: (_, __, ___) => const Icon(Icons.workspace_premium, color: AppColors.teal),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'TaskPulse Micro-Internship Certificate',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      backgroundColor: const Color(0xFFE1E6EE),
                      color: AppColors.teal,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$totalHours of 40 verified hours · $projectCount of 4 approved projects',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF4A5670)),
                  ),
                  if (certificates.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () => ref.read(credentialServiceProvider).shareCertificatePdf(certificates.first),
                        icon: const Icon(Icons.download),
                        label: const Text('Download Certificate PDF', style: TextStyle(fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.teal,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Signed Sprint Badges
            const Text('Signed Sprint Badges', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
            const SizedBox(height: 10),
            if (badges.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Text(
                  'Complete and get paid for a micro-internship sprint to earn your first Ed25519-signed Sprint Badge.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                ),
              )
            else
              ...badges.map((b) {
                final id = b['id']?.toString() ?? '';
                final title = b['gigTitle']?.toString() ?? 'Sprint Badge';
                final cat = b['category']?.toString() ?? 'General';
                final hrs = b['effortHours'] ?? 10;
                final rating = b['clientRating'] ?? 5;
                final verifyUrl = b['verifyUrl']?.toString() ?? 'https://taskpulse-dev-5db73.web.app/verify/$id';

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(color: AppColors.lightBlue, borderRadius: BorderRadius.circular(10)),
                            child: const Icon(Icons.verified, color: AppColors.teal, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0E2F5A))),
                                const SizedBox(height: 3),
                                Text('$cat · $hrs h · ★ $rating/5', style: const TextStyle(fontSize: 12, color: Color(0xFF4A5670))),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(id, style: const TextStyle(fontSize: 11, color: Color(0xFF8A94A6))),
                          TextButton.icon(
                            onPressed: () async {
                              final linkedInUrl = Uri.parse(
                                'https://www.linkedin.com/profile/add?startTask=CERTIFICATION_NAME'
                                '&name=${Uri.encodeComponent(title)}'
                                '&organizationName=${Uri.encodeComponent("QuantNexs Technologies")}'
                                '&certUrl=${Uri.encodeComponent(verifyUrl)}'
                                '&certId=${Uri.encodeComponent(id)}',
                              );
                              await launchUrl(linkedInUrl, mode: LaunchMode.externalApplication);
                            },
                            icon: const Icon(Icons.share, size: 16, color: AppColors.teal),
                            label: const Text('Share to LinkedIn', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.teal)),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 20),

            // Privacy Toggles
            Material(
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: const BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Passport Privacy Settings', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Hide earnings from public profile', style: TextStyle(fontSize: 13)),
                    value: hideEarnings,
                    activeColor: AppColors.teal,
                    onChanged: (val) => ref.read(credentialServiceProvider).updatePrivacySettings(uid: uid, hideEarnings: val),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Hide client names ("Confidential client")', style: TextStyle(fontSize: 13)),
                    value: hideClientNames,
                    activeColor: AppColors.teal,
                    onChanged: (val) => ref.read(credentialServiceProvider).updatePrivacySettings(uid: uid, hideClientNames: val),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Hide profile from recruiter search', style: TextStyle(fontSize: 13)),
                    value: hideFromSearch,
                    activeColor: AppColors.teal,
                    onChanged: (val) => ref.read(credentialServiceProvider).updatePrivacySettings(uid: uid, hideFromRecruiterSearch: val),
                  ),
                  const Divider(height: 20),
                  const Text('India DPDP Data Rights', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0E2F5A))),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            await ref.read(privacyServiceProvider).downloadMyData();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Your DPDP data export has been prepared.'), backgroundColor: AppColors.teal),
                              );
                            }
                          },
                          child: const Text('Download my data', style: TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Delete Account (DPDP)'),
                                content: const Text('This anonymizes your personal data while preserving statutory financial ledger records. Continue?'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA3360D), foregroundColor: Colors.white),
                                    child: const Text('Delete'),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await ref.read(privacyServiceProvider).deleteMyAccount();
                              await ref.read(authServiceProvider).signOut();
                            }
                          },
                          style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFA3360D), side: const BorderSide(color: Color(0xFFA3360D))),
                          child: const Text('Delete account', style: TextStyle(fontSize: 12)),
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
      ),
    );
  }
}
