import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../viewmodels/employer_responses_viewmodel.dart';
import '../widgets/custom_header.dart';

class EmployerResponsesScreen extends StatefulWidget {
  const EmployerResponsesScreen({super.key});

  @override
  State<EmployerResponsesScreen> createState() => _EmployerResponsesScreenState();
}

class _EmployerResponsesScreenState extends State<EmployerResponsesScreen> {
  final EmployerResponsesViewModel _viewModel = EmployerResponsesViewModel();
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // Настройка цвета и текста бейджа текущего статуса
  Map<String, dynamic> _getStatusStyle(String status) {
    switch (status) {
      case 'applied': return {'text': 'Новый', 'color': Colors.grey.shade600};
      case 'review': return {'text': 'Просмотрено', 'color': Colors.blue};
      case 'interview': return {'text': 'Интервью', 'color': AppColors.accent};
      case 'offer': return {'text': 'Оффер', 'color': AppColors.success};
      case 'rejected': return {'text': 'Отказ', 'color': AppColors.error};
      default: return {'text': status, 'color': Colors.grey};
    }
  }

  void _changeStatus(int appId, String newStatus) async {
    bool success = await _viewModel.changeStatus(appId, newStatus);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Статус успешно изменен' : 'Ошибка изменения статуса'),
          backgroundColor: success ? AppColors.success : AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        // Показываем поиск, если откликов > 4
        bool shouldShowSearch = _viewModel.applications.length > 4 || _searchCtrl.text.isNotEmpty;

        return Scaffold(
          backgroundColor: AppColors.secondaryBackground,
          body: Column(
            children: [
              CustomHeader(
                showSearch: shouldShowSearch,
                showProfileButton: true,
                searchController: _searchCtrl,
                onSearch: _viewModel.search,
              ),
              Expanded(
                child: _viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : _viewModel.applications.isEmpty
                    ? const Center(child: Text('У вас пока нет входящих откликов'))
                    : RefreshIndicator(
                        onRefresh: _viewModel.loadData,
                        color: AppColors.accent,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _viewModel.applications.length,
                          itemBuilder: (context, index) {
                            final app = _viewModel.applications[index];
                            final statusStyle = _getStatusStyle(app.status);
                            final sColor = statusStyle['color'] as Color;

                            // Парсинг даты
                            String date = app.createdAt;
                            try {
                              if (date.isNotEmpty) {
                                final d = DateTime.parse(date.replaceAll(' ', 'T'));
                                date = '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
                              }
                            } catch (_) {}

                            return Card(
                              color: Colors.white,
                              elevation: 0,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Верхняя строка: Вакансия и Текущий статус
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Вакансия: ${app.vacancyTitle}', 
                                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: sColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            statusStyle['text'], 
                                            style: TextStyle(color: sColor, fontWeight: FontWeight.bold, fontSize: 12)
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    
                                    // Информация о кандидате
                                    Row(
                                      children: [
                                        const Icon(Icons.person, size: 20, color: Colors.grey),
                                        const SizedBox(width: 8),
                                        Text(app.applicantName ?? 'Неизвестно', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(Icons.phone, size: 20, color: Colors.grey),
                                        const SizedBox(width: 8),
                                        Text(app.phone?.isNotEmpty == true ? app.phone! : 'Телефон не указан', style: TextStyle(color: Colors.grey.shade700)),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(Icons.description, size: 20, color: Colors.grey),
                                        const SizedBox(width: 8),
                                        Expanded(child: Text('Резюме: ${app.cvTitle}', style: TextStyle(color: Colors.grey.shade700))),
                                      ],
                                    ),
                                    
                                    const SizedBox(height: 12),
                                    const Divider(),
                                    
                                    // Нижняя строка: Дата и Кнопка изменения статуса
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(date, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                        
                                        // МЕНЮ ИЗМЕНЕНИЯ СТАТУСА (2 клика)
                                        PopupMenuButton<String>(
                                          onSelected: (newStatus) => _changeStatus(app.id, newStatus),
                                          offset: const Offset(0, 40),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                          itemBuilder: (context) => [
                                            const PopupMenuItem(value: 'review', child: Text('В "Просмотрено"')),
                                            const PopupMenuItem(value: 'interview', child: Text('На "Интервью"')),
                                            const PopupMenuItem(value: 'offer', child: Text('Сделать Оффер')),
                                            const PopupMenuDivider(),
                                            const PopupMenuItem(value: 'rejected', child: Text('Отказ', style: TextStyle(color: AppColors.error))),
                                          ],
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: AppColors.secondaryBackground,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text('Изменить статус', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                                Icon(Icons.arrow_drop_down, size: 18),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        );
      }
    );
  }
}