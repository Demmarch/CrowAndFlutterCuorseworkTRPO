import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/applicant.dart';
import '../models/employer.dart';
import '../models/cv.dart';
import '../models/vacancy.dart';
import '../viewmodels/clients_viewmodel.dart';
import '../widgets/custom_header.dart';

class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key});

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  final ClientsViewModel _viewModel = ClientsViewModel();
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // ==========================================
  // МОДЕРАЦИЯ РЕЗЮМЕ (CV)
  // ==========================================
  void _showEditCvDialog(CV cv) {
    final titleCtrl = TextEditingController(text: cv.title);
    final descCtrl = TextEditingController(text: cv.description);
    bool isActive = cv.isActive;
    
    int? selectedActivityId = cv.activityTypeId;
    if (selectedActivityId == 0 && _viewModel.activityTypes.isNotEmpty) {
      selectedActivityId = _viewModel.activityTypes.first['id'];
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.background,
              title: const Text('Модерация резюме', style: TextStyle(color: AppColors.error)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Должность')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: 'Тип активности'),
                      initialValue: selectedActivityId,
                      items: _viewModel.activityTypes.map((type) {
                        return DropdownMenuItem<int>(value: type['id'], child: Text(type['name']));
                      }).toList(),
                      onChanged: (val) => setDialogState(() => selectedActivityId = val),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Описание')),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Резюме активно'),
                      activeThumbColor: AppColors.accent,
                      value: isActive,
                      onChanged: (val) => setDialogState(() => isActive = val),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена', style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    bool success = await _viewModel.moderateCv(cv.id, {
                      'title': titleCtrl.text,
                      'description': descCtrl.text,
                      'activity_type_id': selectedActivityId,
                      'is_active': isActive,
                    });
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? 'Резюме обновлено' : 'Ошибка'), backgroundColor: success ? AppColors.success : AppColors.error));
                      // Перерисовываем шторку, чтобы данные обновились (в реальном проекте лучше использовать стейт-менеджер для шторки)
                      Navigator.pop(context); 
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                  child: const Text('Принудительно сохранить'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  // ==========================================
  // МОДЕРАЦИЯ ВАКАНСИЙ
  // ==========================================
  void _showEditVacancyDialog(Vacancy vac) {
    final titleCtrl = TextEditingController(text: vac.title);
    final descCtrl = TextEditingController(text: vac.description);
    final salaryMinCtrl = TextEditingController(text: vac.salaryMin > 0 ? vac.salaryMin.toInt().toString() : '');
    final salaryMaxCtrl = TextEditingController(text: vac.salaryMax > 0 ? vac.salaryMax.toInt().toString() : '');
    String selectedStatus = vac.status;

    int? selectedActivityId;
    if (_viewModel.activityTypes.isNotEmpty) {
      final match = _viewModel.activityTypes.where((e) => e['name'] == vac.activityType).toList();
      if (match.isNotEmpty) {
        selectedActivityId = match.first['id'];
      } else {
        selectedActivityId = _viewModel.activityTypes.first['id'];
      }
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.background,
              title: const Text('Модерация вакансии', style: TextStyle(color: AppColors.error)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Название')),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: 'Статус'),
                      initialValue: selectedStatus,
                      items: const [
                        DropdownMenuItem(value: 'active', child: Text('Активна')),
                        DropdownMenuItem(value: 'draft', child: Text('Черновик')),
                        DropdownMenuItem(value: 'closed', child: Text('Закрыта')),
                        DropdownMenuItem(value: 'archived', child: Text('В архиве (Скрыта)')),
                      ],
                      onChanged: (val) => setDialogState(() => selectedStatus = val!),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: TextField(controller: salaryMinCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ЗП от'))),
                        const SizedBox(width: 8),
                        Expanded(child: TextField(controller: salaryMaxCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ЗП до'))),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Описание')),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена', style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    bool success = await _viewModel.moderateVacancy(vac.id, {
                      'title': titleCtrl.text,
                      'description': descCtrl.text,
                      'activity_type_id': selectedActivityId,
                      'salary_min': int.tryParse(salaryMinCtrl.text) ?? 0,
                      'salary_max': int.tryParse(salaryMaxCtrl.text) ?? 0,
                      'status': selectedStatus,
                    });
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? 'Вакансия обновлена' : 'Ошибка'), backgroundColor: success ? AppColors.success : AppColors.error));
                      Navigator.pop(context); 
                    }
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
                  child: const Text('Принудительно сохранить'),
                ),
              ],
            );
          }
        );
      },
    );
  }

  // ==========================================
  // ШТОРКИ ДЕТАЛЕЙ (Просмотр базы клиента)
  // ==========================================
  void _showApplicantDetails(Applicant applicant) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.7, maxChildSize: 0.9, expand: false,
        builder: (_, controller) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(applicant.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('Телефон: ${applicant.phone}', style: const TextStyle(color: Colors.grey, fontSize: 16)),
                const SizedBox(height: 16),
                const Text('База резюме соискателя (вкл. скрытые):', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<CV>>(
                    future: _viewModel.getApplicantCvs(applicant.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      final cvs = snapshot.data ?? [];
                      if (cvs.isEmpty) return const Text('Нет резюме', style: TextStyle(color: Colors.grey));
                      
                      return ListView.builder(
                        controller: controller,
                        itemCount: cvs.length,
                        itemBuilder: (context, index) {
                          final cv = cvs[index];
                          return Card(
                            color: cv.isActive ? Colors.white : Colors.grey.shade200, // Серый фон для скрытых
                            child: ListTile(
                              title: Text(cv.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text(cv.isActive ? 'Активно' : 'Скрыто', style: TextStyle(color: cv.isActive ? AppColors.success : AppColors.error)),
                              trailing: IconButton(icon: const Icon(Icons.edit, color: AppColors.error), onPressed: () => _showEditCvDialog(cv)),
                            ),
                          );
                        },
                      );
                    }
                  ),
                ),
              ],
            ),
          );
        }
      ),
    );
  }

  void _showEmployerDetails(Employer employer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.7, maxChildSize: 0.9, expand: false,
        builder: (_, controller) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(employer.companyName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('Телефон: ${employer.phone}', style: const TextStyle(color: Colors.grey, fontSize: 16)),
                Text('Адрес: ${employer.address}', style: const TextStyle(color: Colors.grey, fontSize: 14)),
                const SizedBox(height: 16),
                const Text('База вакансий работодателя:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<Vacancy>>(
                    future: _viewModel.getEmployerVacancies(employer.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      final vacs = snapshot.data ?? [];
                      if (vacs.isEmpty) return const Text('Нет вакансий', style: TextStyle(color: Colors.grey));
                      
                      return ListView.builder(
                        controller: controller,
                        itemCount: vacs.length,
                        itemBuilder: (context, index) {
                          final vac = vacs[index];
                          return Card(
                            color: vac.status == 'active' ? Colors.white : Colors.grey.shade200,
                            child: ListTile(
                              title: Text(vac.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Статус: ${vac.localizedStatus}'),
                              trailing: IconButton(icon: const Icon(Icons.edit, color: AppColors.error), onPressed: () => _showEditVacancyDialog(vac)),
                            ),
                          );
                        },
                      );
                    }
                  ),
                ),
              ],
            ),
          );
        }
      ),
    );
  }

  // ==========================================
  // ОСНОВНОЙ UI (Списки Клиентов)
  // ==========================================
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        
        // Локальная фильтрация списков по поиску
        final filteredApplicants = _viewModel.applicants.where((a) => a.fullName.toLowerCase().contains(_searchQuery) || a.phone.contains(_searchQuery)).toList();
        final filteredEmployers = _viewModel.employers.where((e) => e.companyName.toLowerCase().contains(_searchQuery) || e.phone.contains(_searchQuery)).toList();

        return Scaffold(
          backgroundColor: AppColors.secondaryBackground,
          body: Column(
            children: [
              CustomHeader(
                showSearch: true,
                showProfileButton: true,
                searchController: _searchCtrl,
                onSearch: (val) => setState(() => _searchQuery = val.toLowerCase()),
                showToggle: true,
                currentSearchMode: _viewModel.currentTab,
                onSearchModeChanged: _viewModel.setTab,
                toggleLabel0: 'Соискатели', 
                toggleLabel1: 'Работодатели',
              ),
              Expanded(
                child: _viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : _viewModel.currentTab == 0
                      // ВКЛАДКА 0: СОИСКАТЕЛИ
                      ? ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredApplicants.length,
                          itemBuilder: (context, index) {
                            final a = filteredApplicants[index];
                            return Card(
                              elevation: 0,
                              child: ListTile(
                                leading: const CircleAvatar(backgroundColor: AppColors.secondaryBackground, child: Icon(Icons.person, color: AppColors.accent)),
                                title: Text(a.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(a.phone.isNotEmpty ? a.phone : 'Телефон не указан'),
                                trailing: const Icon(Icons.folder_open, color: Colors.grey),
                                onTap: () => _showApplicantDetails(a),
                              ),
                            );
                          },
                        )
                      // ВКЛАДКА 1: РАБОТОДАТЕЛИ
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredEmployers.length,
                          itemBuilder: (context, index) {
                            final e = filteredEmployers[index];
                            return Card(
                              elevation: 0,
                              child: ListTile(
                                leading: const CircleAvatar(backgroundColor: AppColors.secondaryBackground, child: Icon(Icons.business, color: AppColors.accent)),
                                title: Text(e.companyName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(e.phone.isNotEmpty ? e.phone : 'Телефон не указан'),
                                trailing: const Icon(Icons.folder_open, color: Colors.grey),
                                onTap: () => _showEmployerDetails(e),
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