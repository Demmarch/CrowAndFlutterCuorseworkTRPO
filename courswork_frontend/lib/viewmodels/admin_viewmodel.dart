import 'package:flutter/material.dart';
import '../models/employee.dart';
import '../services/api_service.dart';

class AdminViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<Employee> employees = [];
  bool isLoading = false;

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      final data = await _apiService.getEmployeesForAdmin();
      employees = data.map((e) => Employee.fromJson(e)).toList();
    } catch (e) {
      print("Ошибка загрузки сотрудников: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateUser(int userId, String? newLogin, String? newPassword, String? newRole) async {
    try {
      Map<String, dynamic> data = {};
      if (newLogin != null && newLogin.isNotEmpty) data['login'] = newLogin;
      if (newPassword != null && newPassword.isNotEmpty) data['password'] = newPassword;
      if (newRole != null) data['role'] = newRole;

      if (data.isEmpty) return true; // Нет изменений

      bool success = await _apiService.adminUpdateUser(userId, data);
      if (success) await loadData(); // Перезагружаем список
      return success;
    } catch (e) {
      print("Ошибка обновления: $e");
      return false;
    }
  }
}