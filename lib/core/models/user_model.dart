class AppUser {
  final String uid;
  final String? phone;
  final String? email;
  final String? name;
  final String role; // 'student', 'company', 'recruiter', 'admin', 'unknown'
  final String? staffRole; // 'super_admin', 'operations', 'quality', etc.
  final bool seenStudentGuide;
  final bool seenCompanyGuide;
  final String? clientOrgId;
  final String? collegeId;
  final String? gradYear;
  final String? dob;
  final bool hasPassedSkillTrace;
  final bool isPremium;

  const AppUser({
    required this.uid,
    this.phone,
    this.email,
    this.name,
    this.role = 'unknown',
    this.staffRole,
    this.seenStudentGuide = false,
    this.seenCompanyGuide = false,
    this.clientOrgId,
    this.collegeId,
    this.gradYear,
    this.dob,
    this.hasPassedSkillTrace = false,
    this.isPremium = false,
  });

  bool get isOnboarded => role != 'unknown' && name != null && name!.isNotEmpty;

  factory AppUser.fromMap(String uid, Map<String, dynamic>? data, {String? staffRoleClaim, bool hasPassedSkillTrace = false, bool isPremiumOverride = false}) {
    if (data == null) {
      return AppUser(
        uid: uid,
        staffRole: staffRoleClaim,
        hasPassedSkillTrace: hasPassedSkillTrace,
        isPremium: isPremiumOverride,
      );
    }
    return AppUser(
      uid: uid,
      phone: data['phone'] as String?,
      email: data['email'] as String?,
      name: data['name'] as String?,
      role: data['role'] as String? ?? 'unknown',
      staffRole: staffRoleClaim ?? data['staffRole'] as String?,
      seenStudentGuide: data['seenStudentGuide'] as bool? ?? false,
      seenCompanyGuide: data['seenCompanyGuide'] as bool? ?? false,
      clientOrgId: data['clientOrgId'] as String?,
      collegeId: data['collegeId'] as String?,
      gradYear: data['gradYear'] as String?,
      dob: data['dob'] as String?,
      hasPassedSkillTrace: hasPassedSkillTrace,
      isPremium: isPremiumOverride || (data['studentPlan'] == 'premium'),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (name != null) 'name': name,
      'role': role,
      if (staffRole != null) 'staffRole': staffRole,
      'seenStudentGuide': seenStudentGuide,
      'seenCompanyGuide': seenCompanyGuide,
      if (clientOrgId != null) 'clientOrgId': clientOrgId,
      if (collegeId != null) 'collegeId': collegeId,
      if (gradYear != null) 'gradYear': gradYear,
      if (dob != null) 'dob': dob,
    };
  }
}
