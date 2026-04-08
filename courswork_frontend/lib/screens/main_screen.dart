import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_colors.dart';
// Импорты соискателя
import 'vacancies_screen.dart';
import 'my_applications_screen.dart';
import 'my_cvs_screen.dart';
// Импорты работодателя
import 'applicants_screen.dart';
import 'my_vacancies_screen.dart';
import 'employer_responses_screen.dart';
// Импорты сотрудников
import 'admin_screen.dart';
import 'clients_screen.dart';
import 'deals_screen.dart';
import 'dictionaries_screen.dart';
import 'finances_screen.dart';

// ЗАГЛУШКИ ДЛЯ СОТРУДНИКОВ (создадим их позже)
class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Center(child: Text(title, style: const TextStyle(fontSize: 20)));
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  String _userRole = '';
  bool _isLoading = true;

  // Списки для динамической сборки меню
  List<Widget> _currentPages = [];
  List<BottomNavigationBarItem> _currentNavBarItems = [];

  @override
  void initState() {
    super.initState();
    _loadRoleAndBuildMenu();
  }

  Future<void> _loadRoleAndBuildMenu() async {
    final prefs = await SharedPreferences.getInstance();
    _userRole = prefs.getString('user_role') ?? 'applicant';

    _buildMenuForRole(_userRole);

    setState(() {
      _isLoading = false;
    });
  }

  // МАРШРУТИЗАТОР ДОСТУПОВ (RBAC)
  void _buildMenuForRole(String role) {
    _currentPages.clear();
    _currentNavBarItems.clear();

    // 1. СОИСКАТЕЛЬ
    if (role == 'applicant') {
      _addTab(const VacanciesScreen(), Icons.search, 'Вакансии');
      _addTab(const MyResponsesScreen(), Icons.send, 'Отклики');
      _addTab(const MyCvsScreen(), Icons.description, 'Резюме');
      return;
    }

    // 2. РАБОТОДАТЕЛЬ
    if (role == 'employer') {
      _addTab(const ApplicantsScreen(), Icons.people, 'Соискатели');
      _addTab(const MyVacanciesScreen(), Icons.business_center, 'Мои вакансии');
      _addTab(const EmployerResponsesScreen(), Icons.inbox, 'Отклики');
      return;
    }

    // 3. СОТРУДНИКИ (Динамическая сборка)
    
    // Админ (Управление доступом)
    if (role == 'admin' || role == 'owner') {
      _addTab(const AdminScreen(), Icons.admin_panel_settings, 'Админ');
    }

    // Клиенты (База данных)
    if (role == 'operator' || role == 'manager' || role == 'admin' || role == 'owner') {
      _addTab(const ClientsScreen(), Icons.groups, 'Клиенты');
    }

    // Сделки
    if (role == 'operator' || role == 'manager' || role == 'accountant' || role == 'owner') {
      _addTab(const DealsScreen(), Icons.handshake, 'Сделки');
    }

    // Справочники
    if (role == 'manager' || role == 'owner') {
      _addTab(const DictionariesScreen(), Icons.library_books, 'Справочники');
    }

    // Финансы
    if (role == 'accountant' || role == 'owner') {
      _addTab(const FinancesScreen(), Icons.account_balance, 'Финансы');
    }

    // Fallback на случай ошибки
    if (_currentPages.isEmpty) {
      _addTab(const PlaceholderScreen('Ограниченный доступ'), Icons.block, 'Блок');
    }
  }

  void _addTab(Widget page, IconData icon, String label) {
    _currentPages.add(page);
    _currentNavBarItems.add(BottomNavigationBarItem(icon: Icon(icon), label: label));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: _currentPages[_currentIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed, // Важно для отображения более 3 элементов
        onTap: (index) => setState(() => _currentIndex = index),
        items: _currentNavBarItems,
      ),
    );
  }
}