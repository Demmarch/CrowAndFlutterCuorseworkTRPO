import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/employee.dart';
import '../viewmodels/admin_viewmodel.dart';
import '../widgets/custom_header.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final AdminViewModel _viewModel = AdminViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // Модальное окно редактирования сотрудника
  void _showEditDialog(Employee emp) {
    final loginCtrl = TextEditingController(text: emp.login);
    final passwordCtrl = TextEditingController();
    String selectedRole = emp.role;

    // Доступные для назначения роли
    final Map<String, String> availableRoles = {
      'admin': 'Администратор',
      'manager': 'Менеджер',
      'operator': 'Оператор',
      'accountant': 'Бухгалтер',
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 24, right: 24, top: 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Управление сотрудником', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: loginCtrl,
                      decoration: const InputDecoration(labelText: 'Логин сотрудника'),
                    ),
                    const SizedBox(height: 16),

                    // Смена роли
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Должность (Роль)'),
                      initialValue: availableRoles.containsKey(selectedRole) ? selectedRole : null,
                      items: availableRoles.entries.map((e) {
                        return DropdownMenuItem<String>(
                          value: e.key,
                          child: Text(e.value),
                        );
                      }).toList(),
                      onChanged: (val) => setModalState(() => selectedRole = val!),
                    ),
                    const SizedBox(height: 16),

                    // Принудительная смена пароля
                    const Text('Смена пароля', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.error)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: passwordCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Новый пароль (оставьте пустым, чтобы не менять)',
                        prefixIcon: Icon(Icons.lock_reset),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Кнопка сохранения
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          Navigator.pop(context); // Закрываем модалку
                          
                          bool success = await _viewModel.updateUser(
                            emp.id, 
                            loginCtrl.text.trim(),
                            passwordCtrl.text.trim(), 
                            selectedRole
                          );
                          
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(success ? 'Данные сотрудника обновлены' : 'Ошибка обновления'),
                                backgroundColor: success ? AppColors.success : AppColors.error,
                              ),
                            );
                          }
                        },
                        child: const Text('Сохранить изменения', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  void _showCreateDialog() {
    final loginCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    String selectedRole = 'operator';

    final Map<String, String> availableRoles = {
      'admin': 'Администратор',
      'manager': 'Менеджер',
      'operator': 'Оператор',
      'accountant': 'Бухгалтер',
    };

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 24, right: 24, top: 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Новый сотрудник', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    TextField(controller: loginCtrl, decoration: const InputDecoration(labelText: 'Логин')),
                    const SizedBox(height: 12),
                    TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
                    const SizedBox(height: 12),
                    TextField(controller: passwordCtrl, decoration: const InputDecoration(labelText: 'Пароль')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Должность (Роль)'),
                      value: selectedRole,
                      items: availableRoles.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                      onChanged: (val) => setModalState(() => selectedRole = val!),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (loginCtrl.text.isEmpty || passwordCtrl.text.isEmpty) return;
                          
                          Navigator.pop(context);
                          
                          bool success = await _viewModel.createEmployee(
                            login: loginCtrl.text.trim(),
                            email: emailCtrl.text.trim(),
                            password: passwordCtrl.text.trim(),
                            role: selectedRole
                          );
                          
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(success ? 'Сотрудник создан' : 'Ошибка создания'),
                              backgroundColor: success ? AppColors.success : AppColors.error,
                            ));
                          }
                        },
                        child: const Text('Создать', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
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
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showCreateDialog(),
            backgroundColor: AppColors.accent,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text('Добавить', style: TextStyle(color: Colors.white)),
          ),
          body: Column(
            children: [
              const CustomHeader(
                showSearch: false, 
                showProfileButton: true, // Чтобы админ мог перейти в ЛК и выйти
              ),
              Expanded(
                child: _viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : _viewModel.employees.isEmpty
                    ? const Center(child: Text('Сотрудники не найдены'))
                    : RefreshIndicator(
                        onRefresh: _viewModel.loadData,
                        color: AppColors.accent,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _viewModel.employees.length,
                          itemBuilder: (context, index) {
                            final emp = _viewModel.employees[index];
                            
                            // Форматируем дату
                            String date = emp.createdAt;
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
                              shape: RoundedRectangleBorder(
                                side: BorderSide(color: Colors.grey.shade200),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.accent.withValues(alpha: 0.1), 
                                  child: const Icon(Icons.admin_panel_settings, color: AppColors.accent)
                                ),
                                title: Text(emp.login, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text('Роль: ${emp.localizedRole}', style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w500)),
                                    const SizedBox(height: 4),
                                    Text('Добавлен: $date', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                                  ],
                                ),
                                trailing: IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.black87),
                                  onPressed: () => _showEditDialog(emp),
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