import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../viewmodels/dictionaries_viewmodel.dart';
import '../widgets/custom_header.dart';

class DictionariesScreen extends StatefulWidget {
  const DictionariesScreen({super.key});

  @override
  State<DictionariesScreen> createState() => _DictionariesScreenState();
}

class _DictionariesScreenState extends State<DictionariesScreen> {
  final DictionariesViewModel _viewModel = DictionariesViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // Диалоговое окно добавления / редактирования
  void _showEditDialog({int? id, String? currentName}) {
    final nameCtrl = TextEditingController(text: currentName ?? '');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          title: Text(id == null ? 'Новый тип активности' : 'Редактировать'),
          content: TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(labelText: 'Название (Например: Удаленка)'),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text('Отмена', style: TextStyle(color: Colors.grey))
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                
                Navigator.pop(context); // Закрываем диалог
                
                bool success = await _viewModel.saveActivityType(
                  id: id, 
                  name: nameCtrl.text.trim()
                );
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Справочник обновлен' : 'Ошибка сохранения'),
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
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showEditDialog(),
            backgroundColor: AppColors.accent,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Добавить', style: TextStyle(color: Colors.white)),
          ),
          body: Column(
            children: [
              const CustomHeader(
                showSearch: false, 
                showProfileButton: true,
              ),
              Expanded(
                child: _viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : _viewModel.activityTypes.isEmpty
                    ? const Center(child: Text('Справочник пуст'))
                    : ListView.builder(
                        padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 80),
                        itemCount: _viewModel.activityTypes.length,
                        itemBuilder: (context, index) {
                          final item = _viewModel.activityTypes[index];
                          
                          return Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              side: BorderSide(color: Colors.grey.shade200),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.accent.withValues(alpha: 0.1),
                                child: const Icon(Icons.category, color: AppColors.accent),
                              ),
                              title: Text(item['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              subtitle: Text('ID в базе: ${item['id']}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              trailing: IconButton(
                                icon: const Icon(Icons.edit, color: Colors.black87),
                                onPressed: () => _showEditDialog(id: item['id'], currentName: item['name']),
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