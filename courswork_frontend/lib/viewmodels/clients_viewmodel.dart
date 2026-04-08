import 'package:flutter/material.dart';
import '../models/applicant.dart';
import '../models/employer.dart';
import '../models/cv.dart';
import '../models/vacancy.dart';
import '../services/api_service.dart';

class ClientsViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  int currentTab = 0; // 0 - Соискатели, 1 - Работодатели
  
  List<Applicant> applicants = [];
  List<Employer> employers = [];
  List<Map<String, dynamic>> activityTypes = [];
  
  bool isLoading = false;
  String searchQuery = "";

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      final futures = await Future.wait([
        _apiService.getApplicants(),
        _apiService.getEmployersForErp(),
        _apiService.getActivityTypes(),
      ]);
      
      applicants = (futures[0]).map((e) => Applicant.fromJson(e)).toList();
      employers = (futures[1]).map((e) => Employer.fromJson(e)).toList();
      activityTypes = futures[2] as List<Map<String, dynamic>>;
    } catch (e) {
      print("Ошибка загрузки базы: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setTab(int index) {
    currentTab = index;
    notifyListeners();
  }

  // --- Загрузка деталей (Резюме / Вакансии) ---
  Future<List<CV>> getApplicantCvs(int applicantId) async {
    final data = await _apiService.getApplicantCvsForErp(applicantId);
    return data.map((e) => CV.fromJson(e)).toList();
  }

  Future<List<Vacancy>> getEmployerVacancies(int employerId) async {
    final data = await _apiService.getEmployerVacanciesForErp(employerId);
    return data.map((e) => Vacancy.fromJson(e)).toList();
  }

  // --- Модерация (Редактирование) ---
  // Мы используем существующие методы updateCv и updateVacancy
  Future<bool> moderateCv(int cvId, Map<String, dynamic> data) async {
    try {
      return await _apiService.updateCv(cvId, data);
    } catch (e) {
      print(e);
      return false;
    }
  }

  Future<bool> moderateVacancy(int vacId, Map<String, dynamic> data) async {
    try {
      return await _apiService.updateVacancy(vacId, data);
    } catch (e) {
      print(e);
      return false;
    }
  }
}