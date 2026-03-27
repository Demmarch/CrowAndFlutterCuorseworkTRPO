import 'package:flutter/material.dart';
import '../models/vacancy.dart';
import '../services/api_service.dart';

class MyVacanciesViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<Vacancy> _allVacancies = [];
  List<Vacancy> vacancies = [];
  List<Map<String, dynamic>> activityTypes = [];
  
  bool isLoading = false;
  String _currentSearchQuery = "";

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      final futures = await Future.wait([
        _apiService.getMyVacancies(),
        _apiService.getActivityTypes(),
      ]);
      
      _allVacancies = (futures[0]).map((e) => Vacancy.fromJson(e)).toList();
      activityTypes = futures[1] as List<Map<String, dynamic>>;
      
      _applySearch();
    } catch (e) {
      print("Ошибка загрузки вакансий работодателя: $e");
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
    vacancies = _allVacancies.where((v) {
      return _currentSearchQuery.isEmpty || 
             v.title.toLowerCase().contains(_currentSearchQuery) ||
             v.description.toLowerCase().contains(_currentSearchQuery) ||
             v.activityType.toLowerCase().contains(_currentSearchQuery);
    }).toList();
    notifyListeners();
  }

  Future<bool> saveVacancy({
    int? id,
    required String title,
    required String description,
    required int activityTypeId,
    required int salaryMin,
    required int salaryMax,
    required String status,
  }) async {
    try {
      final data = {
        'title': title,
        'description': description,
        'activity_type_id': activityTypeId,
        'salary_min': salaryMin,
        'salary_max': salaryMax,
        'status': status, // 'active', 'draft', 'closed', 'archived'
      };

      bool success;
      if (id == null) {
        success = await _apiService.createVacancy(data);
      } else {
        success = await _apiService.updateVacancy(id, data);
      }
      
      if (success) await loadData(); // Перезагружаем список после сохранения
      return success;
    } catch (e) {
      print("Ошибка сохранения вакансии: $e");
      return false;
    }
  }
}