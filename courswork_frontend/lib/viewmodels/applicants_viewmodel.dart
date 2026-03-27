import 'package:flutter/material.dart';
import '../models/applicant.dart';
import '../models/vacancy.dart';
import '../models/cv.dart';
import '../services/api_service.dart';

class ApplicantsViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  // Режим 0 = Соискатели, Режим 1 = Резюме
  int searchMode = 0; 

  List<Applicant> _allApplicants = [];
  List<Applicant> applicants = [];
  
  List<CV> _allCvs = [];
  List<CV> cvs = [];

  bool isLoading = false;
  String _currentSearchQuery = "";

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      // Грузим параллельно и людей, и резюме
      final futures = await Future.wait([
        _apiService.getApplicants(),
        _apiService.searchAllCvs(""), // Пустой запрос = все резюме
      ]);

      _allApplicants = futures[0].map((e) => Applicant.fromJson(e)).toList();
      _allCvs = futures[1].map((e) => CV.fromJson(e)).toList();

      _applySearch();
    } catch (e) {
      print("Ошибка: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void setSearchMode(int mode) {
    searchMode = mode;
    _applySearch(); 
  }

  void search(String query) {
    _currentSearchQuery = query.toLowerCase().trim();
    _applySearch();
  }

  void _applySearch() {
    // Фильтруем людей (Локально)
    applicants = _allApplicants.where((a) {
      return _currentSearchQuery.isEmpty || 
             a.fullName.toLowerCase().contains(_currentSearchQuery) ||
             a.phone.contains(_currentSearchQuery);
    }).toList();

    // Фильтруем резюме (Локально)
    cvs = _allCvs.where((c) {
      return _currentSearchQuery.isEmpty || 
             c.title.toLowerCase().contains(_currentSearchQuery) ||
             c.description.toLowerCase().contains(_currentSearchQuery) ||
             c.activityType.toLowerCase().contains(_currentSearchQuery) ||
             (c.applicantName?.toLowerCase().contains(_currentSearchQuery) ?? false);
    }).toList();

    notifyListeners();
  }

  Future<List<dynamic>> getApplicantCvs(int applicantId) async {
    return await _apiService.getApplicantCvs(applicantId);
  }

  Future<List<Vacancy>> getMyActiveVacancies() async {
    final data = await _apiService.getMyVacancies();
    return data.map((e) => Vacancy.fromJson(e)).where((v) => v.status == 'active').toList();
  }

  Future<String?> makeOffer(int vacancyId, int cvId) async {
    try {
      await _apiService.createOffer(vacancyId, cvId);
      return null;
    } catch (e) {
      return e.toString().replaceAll('Exception: ', '');
    }
  }
}