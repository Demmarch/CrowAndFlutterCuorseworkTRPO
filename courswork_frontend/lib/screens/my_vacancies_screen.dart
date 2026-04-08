import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/vacancy.dart';
import '../viewmodels/my_vacancies_viewmodel.dart';
import '../widgets/custom_header.dart';

class MyVacanciesScreen extends StatefulWidget {
  const MyVacanciesScreen({super.key});

  @override
  State<MyVacanciesScreen> createState() => _MyVacanciesScreenState();
}

class _MyVacanciesScreenState extends State<MyVacanciesScreen> {
  final MyVacanciesViewModel _viewModel = MyVacanciesViewModel();
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // Диалоговое окно (Модалка) создания / редактирования вакансии
  // Диалоговое окно (Модалка) создания / редактирования вакансии
  void _showVacancyDialog([Vacancy? vac]) {
    final titleCtrl = TextEditingController(text: vac?.title ?? '');
    final descCtrl = TextEditingController(text: vac?.description ?? '');

    // ИСПРАВЛЕНО: Безопасная проверка на null перед обращением к полям
    final salaryMinCtrl = TextEditingController(
      text: (vac != null && vac.salaryMin > 0)
          ? vac.salaryMin.toInt().toString()
          : '',
    );
    final salaryMaxCtrl = TextEditingController(
      text: (vac != null && vac.salaryMax > 0)
          ? vac.salaryMax.toInt().toString()
          : '',
    );

    int? selectedActivityId;

    // ИСПРАВЛЕНО: Проверяем, что vac != null, прежде чем искать его activityType
    if (vac != null && _viewModel.activityTypes.isNotEmpty) {
      final match = _viewModel.activityTypes
          .where((e) => e['name'] == vac.activityType)
          .toList();
      if (match.isNotEmpty) selectedActivityId = match.first['id'];
    }

    // Если создаем новую (или тип не найден), ставим первую из списка по умолчанию
    if (selectedActivityId == null && _viewModel.activityTypes.isNotEmpty) {
      selectedActivityId = _viewModel.activityTypes.first['id'];
    }

    String selectedStatus = vac?.status ?? 'active';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 24,
                right: 24,
                top: 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vac == null ? 'Новая вакансия' : 'Редактировать вакансию',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText:
                            'Название вакансии (Например: Flutter-разработчик)',
                      ),
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(
                        labelText: 'Тип активности',
                      ),
                      initialValue:
                          selectedActivityId, // ИСПРАВЛЕНО: используем value вместо initialValue для обновления состояния
                      items: _viewModel.activityTypes.map((type) {
                        return DropdownMenuItem<int>(
                          value: type['id'],
                          child: Text(type['name']),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setModalState(() => selectedActivityId = val),
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: salaryMinCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'ЗП от (руб)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: salaryMaxCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'ЗП до (руб)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: 'Статус вакансии',
                      ),
                      initialValue: selectedStatus,
                      items: const [
                        DropdownMenuItem(
                          value: 'active',
                          child: Text('Активна (Видна соискателям)'),
                        ),
                        DropdownMenuItem(
                          value: 'draft',
                          child: Text('Черновик (Скрыта)'),
                        ),
                        DropdownMenuItem(
                          value: 'closed',
                          child: Text('Закрыта (Сотрудник найден)'),
                        ),
                        DropdownMenuItem(
                          value: 'archived',
                          child: Text('В архиве'),
                        ),
                      ],
                      onChanged: (val) =>
                          setModalState(() => selectedStatus = val!),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: descCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Описание вакансии, требования, условия',
                      ),
                    ),
                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (titleCtrl.text.isEmpty ||
                              selectedActivityId == null)
                            return;

                          Navigator.pop(context); // Закрываем модалку

                          int sMin = int.tryParse(salaryMinCtrl.text) ?? 0;
                          int sMax = int.tryParse(salaryMaxCtrl.text) ?? 0;

                          bool success = await _viewModel.saveVacancy(
                            id: vac?.id,
                            title: titleCtrl.text,
                            description: descCtrl.text,
                            activityTypeId: selectedActivityId!,
                            salaryMin: sMin,
                            salaryMax: sMax,
                            status: selectedStatus,
                          );

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'Вакансия сохранена'
                                      : 'Ошибка сохранения',
                                ),
                                backgroundColor: success
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            );
                          }
                        },
                        child: const Text(
                          'Сохранить',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Настройка цвета бейджа в зависимости от статуса
  Color _getStatusColor(String status) {
    switch (status) {
      case 'active':
        return AppColors.success;
      case 'closed':
        return AppColors.error;
      case 'draft':
        return Colors.orange;
      default:
        return Colors.grey.shade600;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        // Показываем поиск, если вакансий 5 и более ИЛИ если текст поиска уже введен
        bool shouldShowSearch =
            _viewModel.vacancies.length >= 5 || _searchCtrl.text.isNotEmpty;

        return Scaffold(
          backgroundColor: AppColors.secondaryBackground,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showVacancyDialog(),
            backgroundColor: AppColors.accent,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Создать', style: TextStyle(color: Colors.white)),
          ),
          body: Column(
            children: [
              CustomHeader(
                showSearch: shouldShowSearch,
                showProfileButton: true,
                searchController: _searchCtrl,
                onSearch: _viewModel.search,
              ),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(
                    26,
                  ), // Полупрозрачный зеленый
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success.withAlpha(77)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: AppColors.success),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Комиссия сервиса за успешный найм сотрудника: 1500 руб.',
                        style: TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _viewModel.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                        ),
                      )
                    : _viewModel.vacancies.isEmpty
                    ? const Center(child: Text('У вас пока нет вакансий'))
                    : RefreshIndicator(
                        onRefresh: _viewModel.loadData,
                        color: AppColors.accent,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(
                            left: 16,
                            right: 16,
                            top: 16,
                            bottom: 80,
                          ), // bottom padding для FAB
                          itemCount: _viewModel.vacancies.length,
                          itemBuilder: (context, index) {
                            final vac = _viewModel.vacancies[index];
                            final sColor = _getStatusColor(vac.status);

                            String salaryStr =
                                vac.salaryMin > 0 && vac.salaryMax > 0
                                ? '${vac.salaryMin.toInt()} - ${vac.salaryMax.toInt()} руб.'
                                : (vac.salaryMin > 0
                                      ? 'от ${vac.salaryMin.toInt()} руб.'
                                      : 'ЗП не указана');

                            return Card(
                              color: Colors.white,
                              elevation: 0,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            vac.title,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        // Бейдж статуса
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: sColor.withValues(
                                              alpha: 0.1,
                                            ),
                                            border: Border.all(
                                              color: sColor.withValues(
                                                alpha: 0.3,
                                              ),
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            vac.localizedStatus,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: sColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      salaryStr,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.success,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    if (vac.activityType.isNotEmpty) ...[
                                      Text(
                                        vac.activityType,
                                        style: const TextStyle(
                                          color: AppColors.accent,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    Text(
                                      vac.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: () =>
                                            _showVacancyDialog(vac),
                                        icon: const Icon(
                                          Icons.edit,
                                          size: 18,
                                          color: Colors.black87,
                                        ),
                                        label: const Text(
                                          'Редактировать',
                                          style: TextStyle(
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                    ),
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
      },
    );
  }
}
