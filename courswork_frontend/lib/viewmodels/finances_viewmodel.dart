import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class FinancesViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();

  double totalRevenue = 0.0;
  double thisMonthRevenue = 0.0;
  List<Map<String, dynamic>> transactions = [];
  bool isLoading = false;

  String currentUserRole = '';

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      final data = await _apiService.getFinances();
      totalRevenue = (data['total_revenue'] ?? 0).toDouble();

      final prefs = await SharedPreferences.getInstance();
      currentUserRole = prefs.getString('user_role') ?? '';

      final List<dynamic> rawTransactions = data['transactions'] ?? [];
      transactions = rawTransactions
          .map((e) => e as Map<String, dynamic>)
          .toList();

      _calculateThisMonthRevenue();
    } catch (e) {
      print("Ошибка загрузки финансов: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _calculateThisMonthRevenue() {
    thisMonthRevenue = 0.0;
    final now = DateTime.now();

    for (var t in transactions) {
      String dateStr = t['payment_date'] ?? '';
      if (dateStr.isNotEmpty) {
        try {
          final date = DateTime.parse(dateStr.replaceAll(' ', 'T'));
          if (date.year == now.year && date.month == now.month) {
            thisMonthRevenue += (t['commission_amount'] ?? 0).toDouble();
          }
        } catch (_) {}
      }
    }
  }
}
