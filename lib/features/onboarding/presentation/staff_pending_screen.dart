import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';

class StaffPendingScreen extends ConsumerWidget {
  const StaffPendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('QuantNexs Staff Access'),
        automaticallyImplyLeading: false,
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
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4DB),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF8A5A00), width: 2),
                  ),
                  child: const Icon(Icons.shield_outlined, size: 40, color: Color(0xFF8A5A00)),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Your staff access is pending',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0E2F5A),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'QuantNexs internal staff access requires security authorization. A super administrator must assign your staff role before the internal console unlocks.',
                  style: TextStyle(fontSize: 14, color: Color(0xFF4A5670), height: 1.4),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.lightBlue,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.teal.withValues(alpha: 0.3)),
                  ),
                  child: const Column(
                    children: [
                      Text(
                        'Staff roles are set only by a Cloud Function callable by super_admin.',
                        style: TextStyle(fontSize: 13, color: Color(0xFF0E2F5A), fontWeight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Valid sub-roles: super_admin, operations, quality, finance, certificates, support.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF4A5670)),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      // Force refresh token & Firestore profile to detect new approval
                      final user = ref.read(authServiceProvider).currentUser;
                      if (user != null) {
                        await user.getIdTokenResult(true);
                      }
                      ref.invalidate(userProfileProvider);
                    },
                    icon: const Icon(Icons.refresh, color: AppColors.teal),
                    label: const Text('Check Approval Status',
                        style: TextStyle(color: AppColors.teal, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.teal),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => ref.read(authServiceProvider).signOut(),
                  child: const Text('Sign out of staff account',
                      style: TextStyle(color: Color(0xFF4A5670))),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
