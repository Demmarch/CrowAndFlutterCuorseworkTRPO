class Employer {
  final int id;
  final String companyName;
  final String phone;
  final String address;

  Employer({required this.id, required this.companyName, required this.phone, required this.address});

  factory Employer.fromJson(Map<String, dynamic> json) {
    return Employer(
      id: json['id'],
      companyName: json['company_name'] ?? 'Неизвестная компания',
      phone: json['phone'] ?? '',
      address: json['address'] ?? '',
    );
  }
}