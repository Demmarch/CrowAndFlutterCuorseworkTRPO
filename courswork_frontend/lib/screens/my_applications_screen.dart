import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../viewmodels/my_applications_viewmodel.dart';
import '../widgets/custom_header.dart';

class MyResponsesScreen extends StatefulWidget {
  const MyResponsesScreen({super.key});

  @override
  State<MyResponsesScreen> createState() => _MyResponsesScreenState();
}

class _MyResponsesScreenState extends State<MyResponsesScreen> {
  final MyApplicationsViewModel _viewModel = MyApplicationsViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // Настройка цвета и текста бейджа в зависимости от статуса
  Map<String, dynamic> _getStatusStyle(String status) {
    switch (status) {
      case 'applied': return {'text': 'Отправлено', 'color': Colors.grey.shade600};
      case 'review': return {'text': 'Просмотрено', 'color': Colors.blue};
      case 'interview': return {'text': 'Интервью', 'color': AppColors.accent};
      case 'offer': return {'text': 'Оффер', 'color': AppColors.success};
      case 'rejected': return {'text': 'Отказ', 'color': AppColors.error};
      default: return {'text': status, 'color': Colors.grey};
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        return Column(
          children: [
            const CustomHeader(showSearch: false, showProfileButton: true),
            Expanded(
              child: _viewModel.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : _viewModel.applications.isEmpty
                  ? const Center(child: Text('Вы еще никуда не откликались'))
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

                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.secondaryBackground, width: 2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(app.vacancyTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                    ),
                                    // Бейдж статуса
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: sColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: sColor.withOpacity(0.5)),
                                      ),
                                      child: Text(
                                        statusStyle['text'],
                                        style: TextStyle(color: sColor, fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(app.companyName, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w500)),
                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Ваше резюме: ${app.cvTitle}', style: const TextStyle(fontSize: 13, color: Colors.black87)),
                                    Text(date, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  ],
                                )
                              ],
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      }
    );
  }
}