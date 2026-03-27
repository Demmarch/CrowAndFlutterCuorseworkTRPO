import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/applicant.dart';
import '../models/vacancy.dart';
import '../viewmodels/applicants_viewmodel.dart';
import '../widgets/custom_header.dart';

class ApplicantsScreen extends StatefulWidget {
  const ApplicantsScreen({super.key});

  @override
  State<ApplicantsScreen> createState() => _ApplicantsScreenState();
}

class _ApplicantsScreenState extends State<ApplicantsScreen> {
  final ApplicantsViewModel _viewModel = ApplicantsViewModel();
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // Шторка просмотра резюме кандидата
  void _showApplicantDetails(Applicant applicant) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.9,
          expand: false,
          builder: (_, controller) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(applicant.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  if (applicant.phone.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text('Телефон: ${applicant.phone}', style: TextStyle(color: Colors.grey.shade700, fontSize: 16)),
                    ),
                  const SizedBox(height: 24),
                  const Text('Активные резюме кандидата:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  
                  // Загружаем резюме кандидата
                  Expanded(
                    child: FutureBuilder<List<dynamic>>(
                      future: _viewModel.getApplicantCvs(applicant.id),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator(color: AppColors.accent));
                        }
                        if (snapshot.hasError) return Text('Ошибка: ${snapshot.error}');
                        
                        final cvs = snapshot.data ?? [];
                        if (cvs.isEmpty) return const Text('У кандидата нет активных резюме', style: TextStyle(color: Colors.grey));

                        return ListView.builder(
                          controller: controller,
                          itemCount: cvs.length,
                          itemBuilder: (context, index) {
                            final cv = cvs[index];
                            return Card(
                              color: AppColors.secondaryBackground,
                              elevation: 0,
                              margin: const EdgeInsets.only(bottom: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(cv['title'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                    if (cv['activity_type'].toString().isNotEmpty)
                                      Text(cv['activity_type'], style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w500)),
                                    const SizedBox(height: 8),
                                    Text(cv['description'], style: const TextStyle(color: Colors.black87)),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        onPressed: () => _showOfferDialog(cv['id'], cv['title']),
                                        child: const Text('Предложить работу (Оффер)'),
                                      ),
                                    )
                                  ],
                                ),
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
        );
      },
    );
  }

  // Диалог выбора своей вакансии для отправки Оффера
  void _showOfferDialog(int cvId, String cvTitle) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.background,
          title: const Text('Выбор вакансии'),
          content: SizedBox(
            width: double.maxFinite,
            child: FutureBuilder<List<Vacancy>>(
              future: _viewModel.getMyActiveVacancies(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
                final vacancies = snapshot.data ?? [];
                
                if (vacancies.isEmpty) return const Text('У вас нет активных вакансий для оффера.');

                return ListView.builder(
                  shrinkWrap: true,
                  itemCount: vacancies.length,
                  itemBuilder: (context, index) {
                    final vac = vacancies[index];
                    return ListTile(
                      title: Text(vac.title),
                      trailing: const Icon(Icons.send, color: AppColors.accent),
                      onTap: () async {
                        Navigator.pop(context); // Закрываем выбор вакансии
                        Navigator.pop(context); // Закрываем шторку кандидата
                        
                        // Отправляем оффер
                        final error = await _viewModel.makeOffer(vac.id, cvId);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(error == null ? 'Оффер успешно отправлен!' : 'Ошибка: $error'),
                              backgroundColor: error == null ? AppColors.success : AppColors.error,
                            ),
                          );
                        }
                      },
                    );
                  },
                );
              }
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена', style: TextStyle(color: Colors.grey))),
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
        // Логика: показываем поиск, если суммарно элементов > 4
        bool shouldShowSearch = (_viewModel.applicants.length + _viewModel.cvs.length) > 4 || _searchCtrl.text.isNotEmpty;

        return Column(
          children: [
            CustomHeader(
              showSearch: shouldShowSearch,
              showProfileButton: true,
              searchController: _searchCtrl,
              onSearch: _viewModel.search,
              // Включаем переключатель
              showToggle: shouldShowSearch,
              currentSearchMode: _viewModel.searchMode,
              onSearchModeChanged: _viewModel.setSearchMode,
            ),
            Expanded(
              child: _viewModel.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : _viewModel.searchMode == 0
                    ? _buildApplicantsList()
                    : _buildCvsList(),
            ),
          ],
        );
      }
    );
  }

  // СПИСОК 1: Люди
  Widget _buildApplicantsList() {
    if (_viewModel.applicants.isEmpty) return const Center(child: Text('Кандидаты не найдены'));
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _viewModel.applicants.length,
      itemBuilder: (context, index) {
        final a = _viewModel.applicants[index];
        return Card(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: Colors.grey.shade200),
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: AppColors.secondaryBackground, child: Icon(Icons.person, color: AppColors.accent)),
            title: Text(a.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(a.phone.isNotEmpty ? a.phone : 'Телефон не указан'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showApplicantDetails(a),
          ),
        );
      },
    );
  }

  // СПИСОК 2: Резюме (Как вакансии, но наоборот)
  Widget _buildCvsList() {
    if (_viewModel.cvs.isEmpty) return const Center(child: Text('Резюме не найдены'));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _viewModel.cvs.length,
      itemBuilder: (context, index) {
        final cv = _viewModel.cvs[index];
        return Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 12),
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
                children: [
                  Expanded(child: Text(cv.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  if (cv.activityType.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                      child: Text(cv.activityType, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accent)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.person, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(cv.applicantName ?? 'Неизвестно', style: TextStyle(color: Colors.grey.shade800, fontWeight: FontWeight.w500)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                cv.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: Colors.black87),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showOfferDialog(cv.id, cv.title),
                  icon: const Icon(Icons.send, size: 18),
                  label: const Text('Сделать Оффер'),
                ),
              )
            ],
          ),
        );
      },
    );
  }
}