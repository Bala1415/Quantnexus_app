class GigModel {
  final String id;
  final String clientOrgId;
  final String clientOrgName;
  final String clientType;
  final String title;
  final String brief;
  final List<String> checklist;
  final int bountyPaise;
  final int feePaise;
  final int gstPaise;
  final String track;
  final int effortHours;
  final String duration;
  final String state; // DRAFT, FUNDED, MATCHED, IN_PROGRESS, GATE_CHECK, SUBMITTED, REVISION, APPROVED, PAID
  final String? studentUid;
  final bool countsTowardCertificate;
  final int certificateHours;
  final double? matchScore; // e.g. 0.92
  final List<String> reasons;
  final DateTime? deadline;

  const GigModel({
    required this.id,
    required this.clientOrgId,
    required this.clientOrgName,
    required this.clientType,
    required this.title,
    required this.brief,
    required this.checklist,
    required this.bountyPaise,
    required this.feePaise,
    required this.gstPaise,
    required this.track,
    required this.effortHours,
    required this.duration,
    required this.state,
    this.studentUid,
    this.countsTowardCertificate = true,
    this.certificateHours = 10,
    this.matchScore,
    this.reasons = const [],
    this.deadline,
  });

  int get bountyRupees => bountyPaise ~/ 100;

  factory GigModel.fromMap(String id, Map<String, dynamic> data) {
    return GigModel(
      id: id,
      clientOrgId: data['clientOrgId'] as String? ?? '',
      clientOrgName: data['clientOrgName'] as String? ?? 'QuantNexs Partner Client',
      clientType: data['clientType'] as String? ?? 'Verified Partner · Chennai',
      title: data['title'] as String? ?? 'Micro-Internship Task',
      brief: data['brief'] as String? ?? '',
      checklist: (data['checklist'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      bountyPaise: (data['bountyPaise'] as num?)?.toInt() ?? 250000,
      feePaise: (data['feePaise'] as num?)?.toInt() ?? 50000,
      gstPaise: (data['gstPaise'] as num?)?.toInt() ?? 9000,
      track: data['track'] as String? ?? 'General',
      effortHours: (data['effortHours'] as num?)?.toInt() ?? 10,
      duration: data['duration'] as String? ?? '5 days',
      state: data['state'] as String? ?? 'FUNDED',
      studentUid: data['studentUid'] as String?,
      countsTowardCertificate: data['countsTowardCertificate'] as bool? ?? true,
      certificateHours: (data['certificateHours'] as num?)?.toInt() ?? ((data['effortHours'] as num?)?.toInt() ?? 10),
      matchScore: (data['matchScore'] as num?)?.toDouble(),
      reasons: (data['reasons'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      deadline: data['deadline'] != null
          ? (data['deadline'] as dynamic).toDate?.call() as DateTime? ?? DateTime.tryParse(data['deadline'].toString())
          : null,
    );
  }

  GigModel copyWith({
    double? matchScore,
    List<String>? reasons,
  }) {
    return GigModel(
      id: id,
      clientOrgId: clientOrgId,
      clientOrgName: clientOrgName,
      clientType: clientType,
      title: title,
      brief: brief,
      checklist: checklist,
      bountyPaise: bountyPaise,
      feePaise: feePaise,
      gstPaise: gstPaise,
      track: track,
      effortHours: effortHours,
      duration: duration,
      state: state,
      studentUid: studentUid,
      countsTowardCertificate: countsTowardCertificate,
      certificateHours: certificateHours,
      matchScore: matchScore ?? this.matchScore,
      reasons: reasons ?? this.reasons,
      deadline: deadline,
    );
  }
}

class ApplicationModel {
  final String id;
  final String gigId;
  final String studentUid;
  final String pitch;
  final double matchScore;
  final List<String> reasons;
  final String status; // APPLIED, ACCEPTED, REJECTED
  final DateTime? createdAt;

  const ApplicationModel({
    required this.id,
    required this.gigId,
    required this.studentUid,
    required this.pitch,
    this.matchScore = 0.85,
    this.reasons = const [],
    this.status = 'APPLIED',
    this.createdAt,
  });

  factory ApplicationModel.fromMap(String id, Map<String, dynamic> data) {
    return ApplicationModel(
      id: id,
      gigId: data['gigId'] as String? ?? '',
      studentUid: data['studentUid'] as String? ?? '',
      pitch: data['pitch'] as String? ?? '',
      matchScore: (data['matchScore'] as num?)?.toDouble() ?? 0.85,
      reasons: (data['reasons'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      status: data['status'] as String? ?? 'APPLIED',
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as dynamic).toDate?.call() as DateTime? ?? DateTime.tryParse(data['createdAt'].toString())
          : null,
    );
  }
}
