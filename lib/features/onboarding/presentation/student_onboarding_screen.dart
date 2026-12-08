import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';

class StudentOnboardingScreen extends ConsumerStatefulWidget {
  const StudentOnboardingScreen({super.key});

  @override
  ConsumerState<StudentOnboardingScreen> createState() => _StudentOnboardingScreenState();
}

class _StudentOnboardingScreenState extends ConsumerState<StudentOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _collegeCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  String _selectedYear = '3rd Year';
  String _gradYear = '2026';
  DateTime? _dob;
  bool _consentGiven = false;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    try {
      final user = ref.read(authServiceProvider).currentUser;
      if (user != null) {
        if (user.displayName != null && user.displayName!.isNotEmpty) {
          _nameCtrl.text = user.displayName!;
        }
        if (user.email != null && user.email!.isNotEmpty) {
          _emailCtrl.text = user.email!;
        }
        if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) {
          _phoneCtrl.text = user.phoneNumber!.replaceAll('+91', '').trim();
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _collegeCtrl.dispose();
    _deptCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  int _calculateAge(DateTime dob) {
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 19, now.month, now.day),
      firstDate: DateTime(1970),
      lastDate: now,
      helpText: 'Select your Date of Birth',
    );
    if (picked != null) {
      setState(() {
        _dob = picked;
        _errorMessage = null;
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_dob == null) {
      setState(() => _errorMessage = 'Please select your Date of Birth.');
      return;
    }

    final age = _calculateAge(_dob!);
    if (age < 18) {
      setState(() => _errorMessage =
          'Students must be at least 18 years old to join TaskPulse. You are currently $age years old.');
      return;
    }

    final cleanPhone = _phoneCtrl.text.trim().replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.length != 10) {
      setState(() => _errorMessage = 'Please enter a valid 10-digit mobile number.');
      return;
    }

    if (!_consentGiven) {
      setState(() => _errorMessage = 'You must consent to data use to proceed.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = ref.read(authServiceProvider).currentUser;
      if (user == null) throw Exception('User not logged in');

      await ref.read(userServiceProvider).saveStudentOnboarding(
            uid: user.uid,
            phone: '+91$cleanPhone',
            name: _nameCtrl.text.trim(),
            college: _collegeCtrl.text.trim(),
            department: _deptCtrl.text.trim(),
            year: _selectedYear,
            gradYear: _gradYear,
            dob: DateFormat('yyyy-MM-dd').format(_dob!),
            collegeEmail: _emailCtrl.text.trim(),
            authEmail: user.email,
          );

      if (mounted) {
        context.go('/skilltrace');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Student Profile Setup'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => ref.read(authServiceProvider).signOut(),
            child: const Text('Sign out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tell us about yourself',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0E2F5A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Complete your academic profile to unlock TaskPulse micro-internships.',
                style: TextStyle(fontSize: 14, color: Color(0xFF4A5670)),
              ),
              const SizedBox(height: 24),

              // Full Name
              TextFormField(
                controller: _nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Full Name *',
                  hintText: 'e.g. Balavignesh S',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Please enter your full name' : null,
              ),
              const SizedBox(height: 16),

              // Mobile Number
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Mobile Number (for UPI payouts) *',
                  hintText: '10-digit mobile number',
                  prefixText: '+91 ',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) {
                  final digits = (val ?? '').replaceAll(RegExp(r'\D'), '');
                  if (digits.length != 10) return 'Please enter a valid 10-digit mobile number';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // College
              TextFormField(
                controller: _collegeCtrl,
                decoration: InputDecoration(
                  labelText: 'College / University *',
                  hintText: 'e.g. SRM Institute of Science and Technology',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Please enter your college name' : null,
              ),
              const SizedBox(height: 16),

              // Department
              TextFormField(
                controller: _deptCtrl,
                decoration: InputDecoration(
                  labelText: 'Department / Major *',
                  hintText: 'e.g. Computer Science and Engineering',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Please enter your department' : null,
              ),
              const SizedBox(height: 16),

              // Year & Graduation Year Row
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedYear,
                      decoration: InputDecoration(
                        labelText: 'Current Year *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: ['1st Year', '2nd Year', '3rd Year', '4th Year', 'Postgraduate']
                          .map((y) => DropdownMenuItem(value: y, child: Text(y)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedYear = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _gradYear,
                      decoration: InputDecoration(
                        labelText: 'Graduation Year *',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: ['2025', '2026', '2027', '2028', '2029', '2030']
                          .map((y) => DropdownMenuItem(value: y, child: Text(y)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _gradYear = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Date of Birth
              InkWell(
                onTap: _pickDob,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.cake_outlined, color: Color(0xFF4A5670), size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _dob == null
                              ? 'Date of Birth (must be 18+) *'
                              : 'DOB: ${DateFormat('dd MMM yyyy').format(_dob!)} (${_calculateAge(_dob!)} yrs)',
                          style: TextStyle(
                            fontSize: 15,
                            color: _dob == null ? const Color(0xFF7A8699) : const Color(0xFF0E2F5A),
                            fontWeight: _dob != null ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down, color: Color(0xFF4A5670)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // College Email
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'College / Student Email (optional)',
                  hintText: 'e.g. balavignesh@srmist.edu.in',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),

              // Consent checkbox
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.lightBlue,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.teal.withValues(alpha: 0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _consentGiven,
                      activeColor: AppColors.teal,
                      onChanged: (val) => setState(() => _consentGiven = val ?? false),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'I consent to TaskPulse processing my academic records, SkillTrace AI scores, and deliverable submissions for micro-internship matching and micro-credential verification.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF0E2F5A), height: 1.3),
                      ),
                    ),
                  ],
                ),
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

              // Submit button
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text(
                          'Save & Continue',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
