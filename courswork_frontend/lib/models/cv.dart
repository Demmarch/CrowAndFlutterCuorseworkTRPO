class CV {
  final int id;
  final String title;
  final String description;
  final bool isActive;
  final String createdAt;
  final int activityTypeId;
  final String activityType;
  
  // НОВЫЕ ПОЛЯ ДЛЯ РАБОТОДАТЕЛЯ
  final int? applicantId;
  final String? applicantName;

  CV({
    required this.id,
    required this.title,
    required this.description,
    required this.isActive,
    required this.createdAt,
    required this.activityTypeId,
    required this.activityType,
    this.applicantId,
    this.applicantName,
  });

  factory CV.fromJson(Map<String, dynamic> json) {
    return CV(
      id: json['id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      isActive: json['is_active'] ?? true,
      createdAt: json['created_at'] ?? '',
      activityTypeId: json['activity_type_id'] ?? 0,
      activityType: json['activity_type'] ?? '',
      applicantId: json['applicant_id'],
      applicantName: json['applicant_name'],
    );
  }
}