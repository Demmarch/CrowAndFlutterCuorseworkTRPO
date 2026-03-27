import 'package:flutter/material.dart';
import '../models/cv.dart';
import '../services/api_service.dart';

class MyCvsViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<CV> cvs = [];
  List<Map<String, dynamic>> activityTypes = [];
  bool isLoading = false;

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      final futures = await Future.wait([
        _apiService.getMyCvs(),
        _apiService.getActivityTypes(),
      ]);
      
      cvs = (futures[0]).map((e) => CV.fromJson(e)).toList();
      activityTypes = futures[1] as List<Map<String, dynamic>>;
    } catch (e) {
      print("Ошибка загрузки CV: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> saveCv({
    int? id,
    required String title,
    required String description,
    required int activityTypeId,
    required bool isActive,
  }) async {
    try {
      final data = {
        'title': title,
        'description': description,
        'activity_type_id': activityTypeId,
        'is_active': isActive,
      };

      bool success;
      if (id == null) {
        success = await _apiService.createCv(data);
      } else {
        success = await _apiService.updateCv(id, data);
      }
      
      if (success) await loadData(); // Перезагружаем список
      return success;
    } catch (e) {
      print(e);
      return false;
    }
  }
}