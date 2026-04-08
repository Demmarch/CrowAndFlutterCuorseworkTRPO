import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/deal.dart';
import '../services/api_service.dart';

class DealsViewModel extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  List<Deal> _allDeals = [];
  List<Deal> deals = [];
  List<Map<String, dynamic>> availableOffers = [];
  
  bool isLoading = false;
  String _searchQuery = "";
  String currentUserRole = "";

  Future<void> loadData() async {
    isLoading = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      currentUserRole = prefs.getString('user_role') ?? '';

      final futures = await Future.wait([
        _apiService.getDeals(),
        if (['operator', 'manager', 'owner'].contains(currentUserRole)) 
          _apiService.getOffersForDeals() 
        else Future.value([]),
      ]);
      
      _allDeals = (futures[0]).map((e) => Deal.fromJson(e)).toList();
      if (futures.length > 1) {
        availableOffers = List<Map<String, dynamic>>.from(futures[1]);
      }
      
      _applySearch();
    } catch (e) {
      print("Ошибка загрузки сделок: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void search(String query) {
    _searchQuery = query.toLowerCase().trim();
    _applySearch();
  }

  void _applySearch() {
    deals = _allDeals.where((d) {
      return _searchQuery.isEmpty || 
             d.companyName.toLowerCase().contains(_searchQuery) ||
             d.applicantName.toLowerCase().contains(_searchQuery) ||
             d.vacancyTitle.toLowerCase().contains(_searchQuery);
    }).toList();
    notifyListeners();
  }

  Future<bool> createDeal(int applicationId, double commission) async {
    try {
      bool success = await _apiService.createDeal(applicationId, commission);
      if (success) await loadData();
      return success;
    } catch (e) {
      print(e);
      return false;
    }
  }

  Future<String?> changeStatus(int dealId, String status) async {
    try {
      bool success = await _apiService.updateDealStatus(dealId, status);
      if (success) {
        await loadData();
        return null; // Успех
      }
      return "Неизвестная ошибка";
    } catch (e) {
      return e.toString().replaceAll('Exception: ', ''); // Текст ошибки с сервера (например, "Access denied")
    }
  }
}