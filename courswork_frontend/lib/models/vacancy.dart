// lib/models/vacancy.dart
class Vacancy {
  final int id;
  final String title;
  final String description;
  final int salaryMin;
  final int salaryMax;
  final String status;
  final String createdAt;
  final String activityType;
  final String companyName;

  Vacancy({
    required this.id,
    required this.title,
    required this.description,
    required this.salaryMin,
    required this.salaryMax,
    required this.status,
    required this.createdAt,
    required this.activityType,
    required this.companyName,
  });

  factory Vacancy.fromJson(Map<String, dynamic> json) {
    return Vacancy(
      id: json['id'],
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      salaryMin: json['salary_min'] ?? 0,
      salaryMax: json['salary_max'] ?? 0,
      status: json['status'] ?? 'draft',
      createdAt: json['created_at'] ?? '',
      activityType: json['activity_type'] ?? '',
      companyName: json['company_name'] ?? 'Компания скрыта',
    );
  }

  // Перевод статуса на русский
  String get localizedStatus {
    switch (status) {
      case 'active': return 'Активна';
      case 'closed': return 'Закрыта';
      case 'archived': return 'В архиве';
      case 'draft': return 'Черновик';
      default: return status;
    }
  }
}