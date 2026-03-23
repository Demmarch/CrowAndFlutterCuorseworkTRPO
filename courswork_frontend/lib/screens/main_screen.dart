import 'package:flutter/material.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  // Заглушки для наших будущих экранов
  final List<Widget> _pages = [
    const Center(child: Text('Главная страница (Профиль/Статистика)', style: TextStyle(fontSize: 20))),
    const Center(child: Text('Поиск вакансий (Список из БД)', style: TextStyle(fontSize: 20))),
    const Center(child: Text('Поиск соискателей (Список из БД)', style: TextStyle(fontSize: 20))),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Бюро "Перспектива"'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              // Возврат на экран авторизации
              Navigator.pushReplacementNamed(context, '/auth');
            },
          )
        ],
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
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