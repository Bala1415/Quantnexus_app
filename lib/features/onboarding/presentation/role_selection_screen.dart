import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  final String? initialRole;

  const RoleSelectionScreen({super.key, this.initialRole});

  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  late String _selectedRole;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final queryRole = widget.initialRole?.toLowerCase();
    if (queryRole == 'company' ||
        queryRole == 'recruiter' ||
        queryRole == 'admin' ||
        queryRole == 'staff') {
      _selectedRole = queryRole == 'staff' ? 'admin' : queryRole!;
    } else {
      _selectedRole = 'student';
    }
  }

  Future<void> _handleContinue() async {
    final user = ref.read(authServiceProvider).currentUser;
    if (user == null) {
      context.go('/login');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      if (_selectedRole == 'admin') {
        await ref.read(userServiceProvider).registerStaffIntent(
              uid: user.uid,
              phone: user.phoneNumber ?? '',
              email: user.email,
              name: user.displayName,
            );
        if (mounted) {
          context.go('/staff/pending');
        }
      } else if (_selectedRole == 'company') {
        if (mounted) context.go('/onboarding/company');
      } else if (_selectedRole == 'recruiter') {
        if (mounted) context.go('/onboarding/recruiter');
      } else {
        if (mounted) context.go('/onboarding/student');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authServiceProvider).currentUser;
    final userName = user?.displayName;
    final userEmail = user?.email;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Choose Your Role'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton.icon(
            onPressed: () async {
              await ref.read(authServiceProvider).signOut();
              if (context.mounted) {
                context.go('/login');
              }
            },
            icon: const Icon(Icons.logout, color: Colors.white, size: 18),
            label: const Text('Sign out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Welcome header
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.lightBlue,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.teal.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.teal,
                          backgroundImage: user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
                          child: user?.photoURL == null
                              ? const Icon(Icons.person, color: Colors.white, size: 28)
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName != null && userName.isNotEmpty
                                    ? 'Welcome, $userName!'
                                    : 'Welcome to TaskPulse!',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0E2F5A),
                                ),
                              ),
                              if (userEmail != null && userEmail.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  userEmail,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF4A5670),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'I want to use TaskPulse as a:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0E2F5A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Select your account type to continue setup. You can explore other roles later.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF4A5670)),
                  ),
                  const SizedBox(height: 16),

                  // 4 Role Cards
                  _buildRoleCard(
                    roleKey: 'student',
                    title: 'Student',
                    badge: 'Earn & Learn',
                    badgeColor: AppColors.lime,
                    badgeTextColor: const Color(0xFF234400),
                    description:
                        'Pass SkillTrace AI, complete real company micro-projects, earn escrow-protected UPI payouts, and build a verified Micro-Internship Certificate.',
                    icon: Icons.school_rounded,
                  ),
                  const SizedBox(height: 12),
                  _buildRoleCard(
                    roleKey: 'company',
                    title: 'Company / Client',
                    badge: 'Hire & Scope',
                    badgeColor: AppColors.teal,
                    badgeTextColor: Colors.white,
                    description:
                        'Post short deliverables with AI scoping, hire verified students within 24 hours, and release payments safely via escrow.',
                    icon: Icons.business_rounded,
                  ),
                  const SizedBox(height: 12),
                  _buildRoleCard(
                    roleKey: 'recruiter',
                    title: 'Recruiter',
                    badge: 'Source Talent',
                    badgeColor: const Color(0xFF0E2F5A),
                    badgeTextColor: Colors.white,
                    description:
                        'Search pre-assessed students by track, view verified project completion scores, and discover top-performing candidates.',
                    icon: Icons.person_search_rounded,
                  ),
                  const SizedBox(height: 12),
                  _buildRoleCard(
                    roleKey: 'admin',
                    title: 'QuantNexs Staff',
                    badge: 'Internal',
                    badgeColor: const Color(0xFF8A5A00),
                    badgeTextColor: Colors.white,
                    description:
                        'Internal platform operations, SkillTrace assessment audit, deliverable moderation, and dispute settlement.',
                    icon: Icons.shield_rounded,
                  ),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDE8E1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFA3360D)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Color(0xFFA3360D), size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(
                                color: Color(0xFFA3360D),
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Continue button
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _handleContinue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.teal,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              'Continue as ${_getRoleTitle(_selectedRole)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () async {
                        await ref.read(authServiceProvider).signOut();
                        if (context.mounted) {
                          context.go('/login');
                        }
                      },
                      child: const Text(
                        'Not your account? Sign in with a different Google account',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF4A5670),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _getRoleTitle(String role) {
    switch (role) {
      case 'company':
        return 'Company';
      case 'recruiter':
        return 'Recruiter';
      case 'admin':
        return 'QuantNexs Staff';
      default:
        return 'Student';
    }
  }

  Widget _buildRoleCard({
    required String roleKey,
    required String title,
    required String badge,
    required Color badgeColor,
    required Color badgeTextColor,
    required String description,
    required IconData icon,
  }) {
    final isSelected = _selectedRole == roleKey;

    return InkWell(
      onTap: _isSubmitting
          ? null
          : () {
              setState(() => _selectedRole = roleKey);
            },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FAF9) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.teal : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.teal.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.teal : const Color(0xFFF1F4F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : const Color(0xFF0E2F5A),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? AppColors.teal : const Color(0xFF0E2F5A),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: badgeTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF4A5670),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppColors.teal : const Color(0xFFB0BCCB),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
