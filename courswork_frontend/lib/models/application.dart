class Application {
  final int id;
  final String status;
  final String createdAt;
  final String vacancyTitle;
  final String companyName;
  final String cvTitle;
  final String? applicantName; // НОВОЕ ПОЛЕ
  final String? phone;         // НОВОЕ ПОЛЕ

  Application({
    required this.id,
    required this.status,
    required this.createdAt,
    required this.vacancyTitle,
    required this.companyName,
    required this.cvTitle,
    this.applicantName,
    this.phone,
  });

  factory Application.fromJson(Map<String, dynamic> json) {
    return Application(
      id: json['id'],
      status: json['status'] ?? 'applied',
      createdAt: json['created_at'] ?? '',
      vacancyTitle: json['vacancy_title'] ?? '',
      companyName: json['company_name'] ?? '',
      cvTitle: json['cv_title'] ?? '',
      applicantName: json['applicant_name'],
      phone: json['phone'],
    );
  }
}