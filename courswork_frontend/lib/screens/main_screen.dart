import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_colors.dart';
import 'vacancies_screen.dart';
import 'my_applications_screen.dart'; // Создадим на следующем шаге
import 'my_cvs_screen.dart'; // Создадим на следующем шаге

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  String _userRole = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userRole = prefs.getString('user_role') ?? 'applicant';
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // ЛОГИКА ДЛЯ СОИСКАТЕЛЯ
    if (_userRole == 'applicant') {
      final List<Widget> applicantPages = [
        const VacanciesScreen(),
        const MyResponsesScreen(),
        const MyCvsScreen(),
      ];

      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: applicantPages[_currentIndex]),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          selectedItemColor: AppColors.accent,
          unselectedItemColor: Colors.grey,
          onTap: (index) => setState(() => _currentIndex = index),
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Вакансии'),
            BottomNavigationBarItem(icon: Icon(Icons.send), label: 'Отклики'),
            BottomNavigationBarItem(icon: Icon(Icons.description), label: 'Резюме'),
          ],
        ),
      );
    }

    // Заглушка для других ролей (Работодатель, Оператор и т.д.)
    return Scaffold(
      body: Center(child: Text('Интерфейс для роли $_userRole в разработке')),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Главная'),
          BottomNavigationBarItem(icon: Icon(Icons.business), label: 'Кабинет'),
        ],
      ),
    );
  }
}