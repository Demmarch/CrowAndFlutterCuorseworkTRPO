class Employee {
  final int id;
  final String login;
  final String email;
  final String role;
  final String createdAt;

  Employee({
    required this.id,
    required this.login,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'],
      login: json['login'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      createdAt: json['created_at'] ?? '',
    );
  }

  // Красивый перевод ролей
  String get localizedRole {
    switch (role) {
      case 'admin': return 'Администратор';
      case 'operator': return 'Оператор';
      case 'manager': return 'Менеджер';
      case 'accountant': return 'Бухгалтер';
      default: return role;
    }
  }
}