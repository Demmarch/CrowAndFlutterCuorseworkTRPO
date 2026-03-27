import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/vacancy.dart';
import '../services/api_service.dart';

// 1. Модель для хранения настроек фильтра
class VacancyFilter {
  List<String> selectedActivityTypes = [];
  List<String> selectedStatuses = [];
  int? minSalary;
  int? maxSalary;
  DateTime? createdAfter; // Фильтр по дате публикации

  void clear() {
    selectedActivityTypes.clear();
    selectedStatuses.clear();
    minSalary = null;
    maxSalary = null;
    createdAfter = null;
  }
}

// 2. Сама ViewModel
class VacanciesViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<Vacancy> _allLoadedVacancies = [];
  List<Vacancy> vacancies = [];
  
  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasMoreData = true; 
  
  String _currentSearchQuery = "";
  String userRole = "applicant"; // По умолчанию соискатель
  
  // Доступные типы активности с бэкенда
  List<String> availableActivityTypes = [];
  
  // Текущие активные фильтры
  VacancyFilter currentFilter = VacancyFilter();
  
  static const int _limit = 30;

  Future<void> initLoad() async {
    _currentSearchQuery = "";
    currentFilter.clear();
    
    // Получаем роль пользователя, чтобы знать, показывать ли фильтр по статусам
    final prefs = await SharedPreferences.getInstance();
    userRole = prefs.getString('user_role') ?? 'applicant';

    // Параллельно грузим вакансии и справочник активностей
    await Future.wait([
      _fetchData(isRefresh: true),
      _fetchActivityTypes(),
    ]);
  }

  Future<void> _fetchActivityTypes() async {
    try {
      final typesMap = await _apiService.getActivityTypes();
      availableActivityTypes = typesMap.map((e) => e['name'].toString()).toList();
      notifyListeners();
    } catch (e) {
      print("Ошибка загрузки типов активности: $e");
    }
  }

  void search(String query) {
    _currentSearchQuery = query.toLowerCase().trim();
    _applyFilters();
  }

  // Применение фильтров из BottomSheet
  void applyFilters(VacancyFilter newFilter) {
    currentFilter = newFilter;
    _applyFilters();
  }

  void _applyFilters() {
    vacancies = _allLoadedVacancies.where((v) {
      // 1. ПОИСК (Название ИЛИ Описание ИЛИ Активность)
      bool passSearch = _currentSearchQuery.isEmpty || 
          v.title.toLowerCase().contains(_currentSearchQuery) ||
          v.description.toLowerCase().contains(_currentSearchQuery) ||
          v.activityType.toLowerCase().contains(_currentSearchQuery);

      // 2. ТИП АКТИВНОСТИ
      bool passActivity = currentFilter.selectedActivityTypes.isEmpty || 
          currentFilter.selectedActivityTypes.contains(v.activityType);

      // 3. СТАТУС (Если соискатель, этот фильтр всегда пуст, так как сервер отдал только 'active')
      bool passStatus = currentFilter.selectedStatuses.isEmpty || 
          currentFilter.selectedStatuses.contains(v.status);

      // 4. ЗАРПЛАТА (Учитываем вилку)
      bool passMinSalary = currentFilter.minSalary == null || v.salaryMax >= currentFilter.minSalary!;
      bool passMaxSalary = currentFilter.maxSalary == null || (v.salaryMin > 0 && v.salaryMin <= currentFilter.maxSalary!);

      // 5. ДАТА СОЗДАНИЯ
      bool passDate = true;
      if (currentFilter.createdAfter != null && v.createdAt.isNotEmpty) {
        // Парсим дату из Postgres (обычно 'YYYY-MM-DD HH:MM:SS')
        DateTime? vacDate = DateTime.tryParse(v.createdAt.replaceAll(' ', 'T'));
        if (vacDate != null) {
          passDate = vacDate.isAfter(currentFilter.createdAfter!);
        }
      }

      return passSearch && passActivity && passStatus && passMinSalary && passMaxSalary && passDate;
    }).toList();
    
    notifyListeners();

    // ФИКС ТУПИКА ЛЕНИВОЙ ЗАГРУЗКИ:
    // Если после локального фильтра на экране 0 карточек, но на сервере еще есть данные, 
    // автоматически грузим следующую страницу!
    if (vacancies.isEmpty && hasMoreData && !isLoadingMore) {
      loadMore();
    }
  }

  Future<void> loadMore() async {
    if (isLoadingMore || !hasMoreData || isLoading) return;
    isLoadingMore = true;
    
    // Запускаем асинхронную микрозадачу, чтобы не сломать build-процесс Flutter
    Future.microtask(() => notifyListeners());

    try {
      final data = await _apiService.getVacancies(limit: _limit, offset: _allLoadedVacancies.length);
      final newVacancies = data.map((e) => Vacancy.fromJson(e)).toList();
      
      if (newVacancies.length < _limit) hasMoreData = false;
      _allLoadedVacancies.addAll(newVacancies);
      
      _applyFilters(); 
    } catch (e) {
      print("Ошибка подгрузки: $e");
    } finally {
      isLoadingMore = false;
      Future.microtask(() => notifyListeners());
    }
  }

  Future<void> _fetchData({required bool isRefresh}) async {
    isLoading = true;
    if (isRefresh) {
      _allLoadedVacancies.clear();
      hasMoreData = true;
    }
    notifyListeners();

    try {
      final data = await _apiService.getVacancies(limit: _limit, offset: 0);
      _allLoadedVacancies = data.map((e) => Vacancy.fromJson(e)).toList();
      if (_allLoadedVacancies.length < _limit) hasMoreData = false;
      
      _applyFilters();
    } catch (e) {
      print("Ошибка загрузки: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}