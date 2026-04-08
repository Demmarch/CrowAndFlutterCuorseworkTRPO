import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DictionariesViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<Map<String, dynamic>> activityTypes = [];
  bool isLoading = false;

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      activityTypes = await _apiService.getActivityTypes();
    } catch (e) {
      print("Ошибка загрузки справочников: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveActivityType({int? id, required String name}) async {
    try {
      bool success;
      if (id == null) {
        success = await _apiService.createActivityType(name);
      } else {
        success = await _apiService.updateActivityType(id, name);
      }
      
      if (success) await loadData(); // Перезагружаем список
      return success;
    } catch (e) {
      print(e);
      return false;
    }
  }
}