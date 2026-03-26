// lib/screens/welcome_screen.dart
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _darkFooterBackground = Color(0xFF1E1E1E);

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background, // Белый фон
      body: SafeArea(
        child: Column(
          children: [
            // 1. Фиксированный Хедер (всегда виден)
            const _Header(),

            // 2. Скроллируемая область контента
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Основной контент (с отступами)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 60.0),
                      child: Column(
                        children: [
                          const _HeroSection(),
                          const SizedBox(height: 80), // Отступ до карточек

                          const _CardsSection(),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 60), // Отступ перед подвалом

                    // 3. Подвал сайта (Footer)
                    const _Footer(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Виджет Хедера ---
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80, // Фиксированная высота хедера
      padding: const EdgeInsets.symmetric(horizontal: 40.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Colors.black12, width: 1), // Тонкая обводка снизу
        ),
      ),
      child: Row(
        // Используем spaceBetween, чтобы разнести лого и кнопки авторизации
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Левая часть: Логотип
          Row(
            children: [
              const Icon(Icons.business_center, color: Colors.black87, size: 28),
              const SizedBox(width: 8),
              const Text(
                'ПЕРСПЕКТИВА',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),

          // Центральная часть: О НАС
          // Чтобы кнопка была РОВНО по центру, мы используем этот трюк:
          // Хедер разбит на spaceBetween, поэтому мы вставляем сюда виджет,
          // который занимает оставшееся место, и внутри него центрируем кнопку.
          // Либо, более надежно для веба — просто TextButton внутри Row.
          TextButton(
            onPressed: () {
              Navigator.pushNamed(context, '/about');
            },
            child: const Text(
              'О НАС',
              style: TextStyle(fontSize: 16, color: Colors.black87),
            ),
          ),

          // Правая часть: Кнопки авторизации
          Row(
            children: [
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/auth', arguments: {'isLogin': true});
                },
                child: const Text(
                  'ВХОД',
                  style: TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/auth', arguments: {'isLogin': false});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent, // Фиолетовая
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('РЕГИСТРАЦИЯ', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// --- Секция с заголовком и поиском (центрированная) ---
class _HeroSection extends StatelessWidget {
  const _HeroSection();

  @override
  Widget build(BuildContext context) {
    // Ограничиваем максимальную ширину текста, чтобы он не растягивался на весь 4K монитор
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center, // Центрируем элементы колонки
        children: [
          const Text(
            'Найдите работу мечты или лучшего сотрудника',
            textAlign: TextAlign.center, // Центрируем текст внутри виджета
            style: TextStyle(
              fontSize: 36, // Шрифт для веба (макс 48, это хороший баланс)
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Единая база вакансий и резюме бюро "Перспектива"',
            textAlign: TextAlign.center, // Центрируем текст
            style: TextStyle(
              fontSize: 18,
              color: Colors.black54,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 48),

          // Поле поиска (центр, ограничено по ширине)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600), // Ширина поиска
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryBackground, // Светлый фон
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black12), // Обводка, как в Figma
                    ),
                    child: const TextField(
                      decoration: InputDecoration(
                        hintText: 'Должность, навык или компания ...',
                        hintStyle: TextStyle(color: Colors.black38, fontSize: 16),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      backgroundColor: AppColors.accent, // Фиолетовая
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Найти', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Секция с карточками (в линию) ---
class _CardsSection extends StatelessWidget {
  const _CardsSection();

  @override
  Widget build(BuildContext context) {
    // Основной Row для карточек
    return Row(
      mainAxisAlignment: MainAxisAlignment.center, // Центрируем карточки в Row
      crossAxisAlignment: CrossAxisAlignment.start, // Выравниваем по верху
      children: [
        // Карточка 1: Я ищу работу (фиксированная ширина)
        const _WelcomeCard(
          icon: Icons.person_outline_rounded,
          title: 'Я ищу работу',
          description: 'Размещайте своё резюме, откликайтесь на вакансии',
          buttonText: 'Разместить резюме',
          roleType: 'applicant',
        ),
        
        // Отступ между карточками (для веба — побольше)
        const SizedBox(width: 40),

        // Карточка 2: Я ищу сотрудника (фиксированная ширина)
        const _WelcomeCard(
          icon: Icons.business,
          title: 'Я ищу сотрудника',
          description: 'Публикуйте вакансии, просматривайте базу кандидатов',
          buttonText: 'Разместить вакансию',
          roleType: 'employer',
        ),
      ],
    );
  }
}

// --- Вспомогательный виджет Карточки ---
class _WelcomeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String buttonText;
  final String roleType;

  const _WelcomeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.roleType,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: 420, // Ширина карточки
      ),
      child: Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Colors.black12, width: 1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(40.0), // Большие отступы внутри
          child: Column(
            // Выравнивание всего контента по ЛЕВОМУ краю, как в Figma
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start, // Поток сверху вниз
            children: [
              Icon(icon, size: 72, color: Colors.black87),
              const SizedBox(height: 32),
              
              Text(
                title,
                textAlign: TextAlign.start, // Текст по левому краю
                style: const TextStyle(
                  fontSize: 26, 
                  fontWeight: FontWeight.bold, 
                  color: Colors.black87,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              
              Text(
                description,
                textAlign: TextAlign.start, // Текст по левому краю
                style: const TextStyle(
                  fontSize: 16, 
                  color: Colors.black54, 
                  height: 1.5,
                ),
              ),
              
              // Точный отступ между текстом и кнопкой (80 по координатам Figma)
              const SizedBox(height: 80),

              // Кнопка: уменьшена ширина, выровнена по левому краю
              SizedBox(
                width: 220, // Фиксированная ширина кнопки (не растянута)
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacementNamed(context, '/auth', arguments: {'isLogin': false, 'role': roleType});
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0, // Плоская кнопка внутри карточки
                  ),
                  child: Text(
                    buttonText,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.secondaryBackground, // Светлый фон из темы
      padding: const EdgeInsets.symmetric(horizontal: 60.0, vertical: 40.0), // Компактные отступы
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end, // Прижимаем контент к низу
        children: [
          // Левая часть: Логотип и копирайт
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.business, color: Colors.black87, size: 32),
                  const SizedBox(width: 8),
                  const Text(
                    'ПЕРСПЕКТИВА',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24), // Отступ между логотипом и текстом
              const Text(
                '2025© ОАО Перспектива Все права защищены',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                ),
              ),
            ],
          ),

          // Правая часть: Контакты и Оферта
          Column(
            crossAxisAlignment: CrossAxisAlignment.end, // Выравнивание по правому краю
            children: [
              const Text(
                'Контакты: Тел: +79123141476 email: example@gmail.com',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 24), // Синхронный отступ с левой колонкой
              InkWell(
                onTap: () async {
                  // Ссылка на скачивание нашего файла
                  final Uri url = Uri.parse('http://127.0.0.1:8080/api/download/offer');
                  
                  try {
                    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
                      throw Exception('Не удалось запустить ссылку');
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Слишком частые запросы или файл не найден'),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                },
                child: const Text(
                  'Оферта',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                    decoration: TextDecoration.underline, // Подчеркивание для вида ссылки
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}