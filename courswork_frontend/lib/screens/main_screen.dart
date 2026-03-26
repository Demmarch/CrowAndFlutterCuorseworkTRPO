import 'package:flutter/material.dart';
//import 'home_screen.dart'; // Предполагаю, что ты создашь или создал этот экран
import 'vacancies_screen.dart';
import '../theme/app_colors.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 1; // Сразу ставим 1, чтобы при входе открывались Вакансии для теста

  // Заменяем заглушки на реальные экраны
  final List<Widget> _pages = [
    const Center(child: Text('Главная страница (В разработке)')), // Заменишь на HomeScreen
    const VacanciesScreen(), // <--- Вставляем наш экран вакансий
    const Center(child: Text('Поиск соискателей (В разработке)')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      // ВАЖНО: Мы убрали глобальный AppBar, так как в VacanciesScreen есть свой хедер!
      body: SafeArea(
        child: _pages[_currentIndex],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: AppColors.accent, // Подсветка активной вкладки
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Главная'),
          BottomNavigationBarItem(icon: Icon(Icons.work), label: 'Вакансии'),
          BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Соискатели'),
        ],
      ),
    );
  }
}