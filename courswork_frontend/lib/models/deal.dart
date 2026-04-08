class Deal {
  final int id;
  final double commissionAmount;
  final String status;
  final String dealDate;
  final String paymentDate;
  final int applicationId;
  final String vacancyTitle;
  final String companyName;
  final String applicantName;
  final String operatorLogin;

  Deal({
    required this.id, required this.commissionAmount, required this.status, required this.dealDate,
    required this.paymentDate, required this.applicationId, required this.vacancyTitle,
    required this.companyName, required this.applicantName, required this.operatorLogin,
  });

  factory Deal.fromJson(Map<String, dynamic> json) {
    return Deal(
      id: json['id'],
      commissionAmount: (json['commission_amount'] ?? 0).toDouble(),
      status: json['status'] ?? 'pending',
      dealDate: json['deal_date'] ?? '',
      paymentDate: json['payment_date'] ?? '',
      applicationId: json['application_id'] ?? 0,
      vacancyTitle: json['vacancy_title'] ?? '',
      companyName: json['company_name'] ?? '',
      applicantName: json['applicant_name'] ?? '',
      operatorLogin: json['operator_login'] ?? '',
    );
  }

  String get localizedStatus {
    switch (status) {
      case 'pending': return 'Ожидает оплаты';
      case 'paid': return 'Оплачено';
      case 'cancelled': return 'Отменена';
      default: return status;
    }
  }
}