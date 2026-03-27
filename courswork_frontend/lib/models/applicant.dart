class Applicant {
  final int id;
  final String firstName;
  final String lastName;
  final String middleName;
  final String phone;

  Applicant({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.middleName,
    required this.phone,
  });

  factory Applicant.fromJson(Map<String, dynamic> json) {
    return Applicant(
      id: json['id'],
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      middleName: json['middle_name'] ?? '',
      phone: json['phone'] ?? '',
    );
  }

  // Вспомогательный геттер для красивого вывода ФИО
  String get fullName {
    final parts = [lastName, firstName, middleName].where((e) => e.isNotEmpty).toList();
    return parts.isEmpty ? 'Неизвестный кандидат' : parts.join(' ');
  }
}