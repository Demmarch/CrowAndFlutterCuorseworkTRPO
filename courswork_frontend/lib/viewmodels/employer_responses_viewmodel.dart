import 'package:flutter/material.dart';
import '../models/application.dart';
import '../services/api_service.dart';

class EmployerResponsesViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<Application> _allApplications = [];
  List<Application> applications = [];
  
  bool isLoading = false;
  String _currentSearchQuery = "";

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      final data = await _apiService.getEmployerApplications();
      _allApplications = data.map((e) => Application.fromJson(e)).toList();
      _applySearch();
    } catch (e) {
      print("Ошибка загрузки откликов работодателя: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void search(String query) {
    _currentSearchQuery = query.toLowerCase().trim();
    _applySearch();
  }

  void _applySearch() {
    applications = _allApplications.where((a) {
      return _currentSearchQuery.isEmpty || 
             a.vacancyTitle.toLowerCase().contains(_currentSearchQuery) ||
             a.cvTitle.toLowerCase().contains(_currentSearchQuery) ||
             (a.applicantName?.toLowerCase().contains(_currentSearchQuery) ?? false);
    }).toList();
    notifyListeners();
  }

  Future<bool> changeStatus(int appId, String newStatus) async {
    try {
      bool success = await _apiService.updateApplicationStatus(appId, newStatus);
      if (success) {
        await loadData(); // Перезагружаем список, чтобы обновить UI и сортировку
      }
      return success;
    } catch (e) {
      print("Ошибка изменения статуса: $e");
      return false;
    }
  }
}