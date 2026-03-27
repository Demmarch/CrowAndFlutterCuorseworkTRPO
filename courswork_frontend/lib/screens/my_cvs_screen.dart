import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/cv.dart';
import '../viewmodels/my_cvs_viewmodel.dart';
import '../widgets/custom_header.dart';

class MyCvsScreen extends StatefulWidget {
  const MyCvsScreen({super.key});

  @override
  State<MyCvsScreen> createState() => _MyCvsScreenState();
}

class _MyCvsScreenState extends State<MyCvsScreen> {
  final MyCvsViewModel _viewModel = MyCvsViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  void _showCvDialog([CV? cv]) {
    final titleCtrl = TextEditingController(text: cv?.title ?? '');
    final descCtrl = TextEditingController(text: cv?.description ?? '');
    bool isActive = cv?.isActive ?? true;
    int? selectedActivityId = cv?.activityTypeId;

    if ((selectedActivityId == null || selectedActivityId == 0) && _viewModel.activityTypes.isNotEmpty) {
      selectedActivityId = _viewModel.activityTypes.first['id'];
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.background,
              title: Text(cv == null ? 'Новое резюме' : 'Редактировать резюме'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Желаемая должность'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: 'Тип активности'),
                      initialValue: selectedActivityId,
                      items: _viewModel.activityTypes.map((type) {
                        return DropdownMenuItem<int>(
                          value: type['id'],
                          child: Text(type['name']),
                        );
                      }).toList(),
                      onChanged: (val) => setDialogState(() => selectedActivityId = val),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'О себе / Опыт работы'),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Резюме активно'),
                      subtitle: const Text('Видно работодателям'),
                      activeColor: AppColors.accent,
                      value: isActive,
                      onChanged: (val) => setDialogState(() => isActive = val),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Отмена', style: TextStyle(color: Colors.grey)),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (titleCtrl.text.isEmpty || selectedActivityId == null) return;
                    
                    Navigator.pop(context); // Закрываем диалог
                    bool success = await _viewModel.saveCv(
                      id: cv?.id,
                      title: titleCtrl.text,
                      description: descCtrl.text,
                      activityTypeId: selectedActivityId!,
                      isActive: isActive,
                    );
                    
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success ? 'Успешно сохранено' : 'Ошибка сохранения'),
                          backgroundColor: success ? AppColors.success : AppColors.error,
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                  child: const Text('Сохранить', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          }
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: AppColors.secondaryBackground,
          floatingActionButton: FloatingActionButton(
            onPressed: () => _showCvDialog(),
            backgroundColor: AppColors.accent,
            child: const Icon(Icons.add, color: Colors.white),
          ),
          body: Column(
            children: [
              const CustomHeader(showSearch: false, showProfileButton: true),
              Expanded(
                child: _viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : _viewModel.cvs.isEmpty
                    ? const Center(child: Text('У вас пока нет резюме'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _viewModel.cvs.length,
                        itemBuilder: (context, index) {
                          final cv = _viewModel.cvs[index];
                          // Если резюме неактивно, делаем карточку полупрозрачной
                          return Opacity(
                            opacity: cv.isActive ? 1.0 : 0.6,
                            child: Card(
                              color: Colors.white,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                title: Text(cv.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 6),
                                    Text(cv.activityType, style: const TextStyle(color: AppColors.accent)),
                                    const SizedBox(height: 6),
                                    Text(cv.isActive ? 'Активно' : 'Скрыто', 
                                      style: TextStyle(color: cv.isActive ? AppColors.success : Colors.grey, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.grey),
                                  onPressed: () => _showCvDialog(cv),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      }
    );
  }
}