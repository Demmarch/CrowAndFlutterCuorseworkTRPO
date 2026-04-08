import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../viewmodels/deals_viewmodel.dart';
import '../widgets/custom_header.dart';

class DealsScreen extends StatefulWidget {
  const DealsScreen({super.key});

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> {
  final DealsViewModel _viewModel = DealsViewModel();
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // Цвет бейджа
  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'paid':
        return AppColors.success;
      case 'cancelled':
        return AppColors.error;
      default:
        return Colors.grey;
    }
  }

  // Диалог создания сделки (Доступно только Операторам/Менеджерам/Владельцам)
  void _showCreateDealDialog() {
    int? selectedOfferId;
    final commissionCtrl = TextEditingController(text: '1500');

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.background,
              title: const Text('Создание сделки'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_viewModel.availableOffers.isEmpty)
                      const Text(
                        'Нет успешных офферов, ожидающих сделки.',
                        style: TextStyle(color: AppColors.error),
                      )
                    else
                      DropdownButtonFormField<int>(
                        decoration: const InputDecoration(
                          labelText: 'Выберите Оффер',
                        ),
                        initialValue: selectedOfferId,
                        isExpanded: true,
                        items: _viewModel.availableOffers.map((offer) {
                          return DropdownMenuItem<int>(
                            value: offer['id'],
                            child: Text(
                              offer['display_text'],
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) =>
                            setDialogState(() => selectedOfferId = val),
                      ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: commissionCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Сумма комиссии фирмы (Руб)',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Отмена',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  onPressed: _viewModel.availableOffers.isEmpty
                      ? null
                      : () async {
                          if (selectedOfferId == null ||
                              commissionCtrl.text.isEmpty)
                            return;
                          Navigator.pop(context);

                          double comm =
                              double.tryParse(commissionCtrl.text) ?? 0.0;
                          bool success = await _viewModel.createDeal(
                            selectedOfferId!,
                            comm,
                          );

                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  success
                                      ? 'Сделка создана'
                                      : 'Ошибка создания',
                                ),
                                backgroundColor: success
                                    ? AppColors.success
                                    : AppColors.error,
                              ),
                            );
                          }
                        },
                  child: const Text('Создать'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Смена статуса (Проверка прав доступа встроена)
  void _changeStatus(int dealId, String status) async {
    String? error = await _viewModel.changeStatus(dealId, status);
    if (mounted) {
      if (error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Статус изменен'),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка: $error'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        bool canCreateDeal = [
          'operator',
          'manager',
          'owner',
        ].contains(_viewModel.currentUserRole);
        bool canMarkPaid = [
          'accountant',
          'owner',
        ].contains(_viewModel.currentUserRole);

        return Scaffold(
          backgroundColor: AppColors.secondaryBackground,
          floatingActionButton: canCreateDeal
              ? FloatingActionButton.extended(
                  onPressed: _showCreateDealDialog,
                  backgroundColor: AppColors.accent,
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text(
                    'Оформить сделку',
                    style: TextStyle(color: Colors.white),
                  ),
                )
              : null,
          body: Column(
            children: [
              CustomHeader(
                showSearch: true,
                showProfileButton: true,
                searchController: _searchCtrl,
                onSearch: _viewModel.search,
              ),
              Expanded(
                child: _viewModel.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                        ),
                      )
                    : _viewModel.deals.isEmpty
                    ? const Center(child: Text('Сделки не найдены'))
                    : RefreshIndicator(
                        onRefresh: _viewModel.loadData,
                        color: AppColors.accent,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _viewModel.deals.length,
                          itemBuilder: (context, index) {
                            final d = _viewModel.deals[index];
                            final sColor = _getStatusColor(d.status);

                            // Парсим дату
                            String dateStr = d.dealDate;
                            if (dateStr.isNotEmpty) {
                              try {
                                final date = DateTime.parse(
                                  dateStr.replaceAll(' ', 'T'),
                                );
                                dateStr =
                                    '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
                              } catch (_) {}
                            }

                            return Card(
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
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Сделка #${d.id}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 18,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: sColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            d.localizedStatus,
                                            style: TextStyle(
                                              color: sColor,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 24),
                                    Text(
                                      'Работодатель: ${d.companyName}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Соискатель: ${d.applicantName}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Вакансия: ${d.vacancyTitle}',
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Комиссия: ${d.commissionAmount.toInt()} руб.',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: AppColors.accent,
                                          ),
                                        ),
                                        Text(
                                          dateStr,
                                          style: const TextStyle(
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    // Кнопки управления статусом
                                    if (d.status == 'pending')
                                      Row(
                                        children: [
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: () => _changeStatus(
                                                d.id,
                                                'cancelled',
                                              ),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor:
                                                    AppColors.error,
                                              ),
                                              child: const Text('Отменить'),
                                            ),
                                          ),
                                          if (canMarkPaid) ...[
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () =>
                                                    _changeStatus(d.id, 'paid'),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.success,
                                                ),
                                                child: const Text('Оплачено'),
                                              ),
                                            ),
                                          ],
                                        ],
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
