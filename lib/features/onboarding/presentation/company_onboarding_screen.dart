import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/user_service.dart';

class CompanyOnboardingScreen extends ConsumerStatefulWidget {
  const CompanyOnboardingScreen({super.key});

  @override
  ConsumerState<CompanyOnboardingScreen> createState() => _CompanyOnboardingScreenState();
}

class _CompanyOnboardingScreenState extends ConsumerState<CompanyOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactNameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _companyNameCtrl = TextEditingController();
  final _taxIdCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authServiceProvider).currentUser;
    if (user != null) {
      if (user.displayName != null && user.displayName!.isNotEmpty) {
        _contactNameCtrl.text = user.displayName!;
      }
      if (user.email != null && user.email!.isNotEmpty) {
        _emailCtrl.text = user.email!;
      }
      if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) {
        _phoneCtrl.text = user.phoneNumber!.replaceAll('+91', '').trim();
      }
    }
  }

  @override
  void dispose() {
    _contactNameCtrl.dispose();
    _phoneCtrl.dispose();
    _companyNameCtrl.dispose();
    _taxIdCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final taxId = _taxIdCtrl.text.trim().toUpperCase();
    if (taxId.length != 10 && taxId.length != 15) {
      setState(() => _errorMessage = 'Please enter a valid 10-character PAN or 15-character GSTIN');
      return;
    }

    final cleanPhone = _phoneCtrl.text.trim().replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.length != 10) {
      setState(() => _errorMessage = 'Please enter a valid 10-digit contact mobile number.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = ref.read(authServiceProvider).currentUser;
      if (user == null) throw Exception('User not logged in');

      await ref.read(userServiceProvider).saveCompanyOnboarding(
            uid: user.uid,
            phone: '+91$cleanPhone',
            contactName: _contactNameCtrl.text.trim(),
            companyName: _companyNameCtrl.text.trim(),
            panOrGstin: taxId,
            email: _emailCtrl.text.trim(),
          );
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
        title: const Text('Company Onboarding'),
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
                'Register your organization',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0E2F5A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Post short paid projects and access pre-vetted student talent.',
                style: TextStyle(fontSize: 14, color: Color(0xFF4A5670)),
              ),
              const SizedBox(height: 24),

              // Contact Name
              TextFormField(
                controller: _contactNameCtrl,
                decoration: InputDecoration(
                  labelText: 'Primary Contact Name *',
                  hintText: 'e.g. Anand Kumar',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Please enter primary contact name' : null,
              ),
              const SizedBox(height: 16),

              // Contact Phone
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Contact Mobile Number *',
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

              // Company Name
              TextFormField(
                controller: _companyNameCtrl,
                decoration: InputDecoration(
                  labelText: 'Company / Organization Name *',
                  hintText: 'e.g. Acme Innovations Pvt Ltd',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) =>
                    (val == null || val.trim().isEmpty) ? 'Please enter company name' : null,
              ),
              const SizedBox(height: 16),

              // Tax ID
              TextFormField(
                controller: _taxIdCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'PAN or GSTIN *',
                  hintText: 'e.g. AABCA1234F or 33AABCA1234F1Z5',
                  helperText: '10-digit PAN or 15-digit GSTIN for verification & invoice',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter PAN or GSTIN';
                  final t = val.trim().toUpperCase();
                  if (t.length != 10 && t.length != 15) {
                    return 'PAN must be 10 characters or GSTIN 15 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Official Email
              TextFormField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Official Work Email *',
                  hintText: 'e.g. anand@acme.com',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) return 'Please enter official email';
                  if (!val.contains('@') || !val.contains('.')) return 'Please enter a valid email address';
                  return null;
                },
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
                          'Register Organization',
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
