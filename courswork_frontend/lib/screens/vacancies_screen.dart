import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';

class VacanciesScreen extends StatefulWidget {
  const VacanciesScreen({super.key});

  @override
  State<VacanciesScreen> createState() => _VacanciesScreenState();
}

class _VacanciesScreenState extends State<VacanciesScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  
  late Future<List<dynamic>> _vacanciesFuture;

  @override
  void initState() {
    super.initState();
    _vacanciesFuture = _apiService.getVacancies();
  }

  // Метод для обновления списка при поиске/пулл-ту-рефреше
  Future<void> _refreshData() async {
    setState(() {
      _vacanciesFuture = _apiService.getVacancies();
    });
  }

  // Заглушка для отклика на вакансию
  void _showApplyModal(BuildContext context, String vacancyTitle) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Отклик на: $vacancyTitle',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text('Выберите резюме для отправки:'),
              const SizedBox(height: 12),
              // Имитация списка резюме
              ListTile(
                leading: const Icon(Icons.description, color: AppColors.accent),
                title: const Text('Моё основное резюме'),
                subtitle: const Text('Обновлено вчера'),
                tileColor: AppColors.secondaryBackground,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onTap: () {
                  Navigator.pop(context); // Закрываем модалку
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Отклик успешно отправлен!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Хедер с поиском (Всегда на виду)
        Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: AppColors.background,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              // Лого и Название
              const Row(
                children: [
                  Icon(Icons.business_center, color: AppColors.accent, size: 28),
                  SizedBox(width: 8),
                  Text(
                    'Перспектива',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Строка поиска и фильтр
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Поиск вакансий...',
                        prefixIcon: const Icon(Icons.search, color: Colors.grey),
                        filled: true,
                        fillColor: AppColors.secondaryBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Кнопка фильтра
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.tune, color: Colors.white),
                      onPressed: () {
                        // TODO: Добавить логику фильтрации
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Фильтры в разработке')),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Список карточек
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: _vacanciesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(
                  child: Text('Ошибка: ${snapshot.error}', style: const TextStyle(color: AppColors.error)),
                );
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text('Нет активных вакансий'));
              }

              final vacancies = snapshot.data!;

              return RefreshIndicator(
                onRefresh: _refreshData,
                color: AppColors.accent,
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: vacancies.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    final vac = vacancies[index];
                    
                    // Форматируем зарплату (проверка на null)
                    final minSalary = vac['salary_min'] ?? 0;
                    final maxSalary = vac['salary_max'] ?? 0;
                    String salaryStr = minSalary > 0 && maxSalary > 0 
                        ? '$minSalary - $maxSalary руб.' 
                        : (minSalary > 0 ? 'от $minSalary руб.' : 'Зарплата не указана');

                    return _buildVacancyCard(
                      title: vac['title'] ?? 'Без названия',
                      company: vac['company_name'] ?? 'Компания скрыта',
                      salary: salaryStr,
                      description: vac['description'] ?? '',
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildVacancyCard({
    required String title,
    required String company,
    required String salary,
    required String description,
  }) {
    // ВАЖНО: Цвет 0xFFF3F4F6 (AppColors.secondaryBackground) очень светлый. 
    // Если сделать им текст на белом фоне, его не будет видно.
    // Поэтому я использую его как фон для "плашки" с названием компании, а текст делаю темно-серым.
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondaryBackground, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Первый столбец: Инфа
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  salary,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success, // Наш зеленый цвет
                  ),
                ),
                const SizedBox(height: 8),
                // Название компании на фоне secondaryBackground
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryBackground,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    company,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  description,
                  maxLines: 2, // Ограничение в 2 строки
                  overflow: TextOverflow.ellipsis, // Замена на 3 точки
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          
          // Второй столбец: Кнопка
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 8), // Небольшой отступ сверху для выравнивания
              ElevatedButton(
                onPressed: () => _showApplyModal(context, title),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Откликнуться', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}