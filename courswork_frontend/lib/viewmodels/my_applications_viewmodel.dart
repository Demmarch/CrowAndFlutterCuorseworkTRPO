import 'package:flutter/material.dart';
import '../models/application.dart';
import '../services/api_service.dart';

class MyApplicationsViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  List<Application> applications = [];
  bool isLoading = false;

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      final data = await _apiService.getMyApplications();
      applications = data.map((e) => Application.fromJson(e)).toList();
    } catch (e) {
      print("Ошибка загрузки откликов: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}