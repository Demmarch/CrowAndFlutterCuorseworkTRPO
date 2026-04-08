import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../viewmodels/finances_viewmodel.dart';
import '../widgets/custom_header.dart';

class FinancesScreen extends StatefulWidget {
  const FinancesScreen({super.key});

  @override
  State<FinancesScreen> createState() => _FinancesScreenState();
}

class _FinancesScreenState extends State<FinancesScreen> {
  final FinancesViewModel _viewModel = FinancesViewModel();

  @override
  void initState() {
    super.initState();
    _viewModel.loadData();
  }

  // Виджет красивой карточки с суммой
  Widget _buildSummaryCard(String title, double amount, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withAlpha(26),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withAlpha(77)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13))),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${amount.toInt()} ₽', 
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        return Scaffold(
          backgroundColor: AppColors.secondaryBackground,
          body: Column(
            children: [
              const CustomHeader(
                showSearch: false, 
                showProfileButton: true,
              ),
              Expanded(
                child: _viewModel.isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : RefreshIndicator(
                      onRefresh: _viewModel.loadData,
                      color: AppColors.accent,
                      child: CustomScrollView(
                        slivers: [
                          // БЛОК 1: Сводка (Две карточки)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  _buildSummaryCard('ВЫРУЧКА ЗА МЕСЯЦ', _viewModel.thisMonthRevenue, Colors.blue.shade700, Icons.calendar_month),
                                  const SizedBox(width: 12),
                                  _buildSummaryCard('ОБЩАЯ ВЫРУЧКА', _viewModel.totalRevenue, AppColors.success, Icons.account_balance_wallet),
                                ],
                              ),
                            ),
                          ),
                          
                          // БЛОК 2: Заголовок истории
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                              child: Text('История поступлений', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            ),
                          ),

                          // БЛОК 3: Список транзакций
                          _viewModel.transactions.isEmpty
                            ? const SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.all(32.0),
                                  child: Center(child: Text('Оплаченных сделок пока нет')),
                                ),
                              )
                            : SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final t = _viewModel.transactions[index];
                                    
                                    // Форматирование даты
                                    String dateStr = t['payment_date'] ?? '';
                                    if (dateStr.isNotEmpty) {
                                      try {
                                        final date = DateTime.parse(dateStr.replaceAll(' ', 'T'));
                                        dateStr = '${date.day.toString().padLeft(2,'0')}.${date.month.toString().padLeft(2,'0')}.${date.year}';
                                      } catch (_) {}
                                    }

                                    return Card(
                                      elevation: 0,
                                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      child: ListTile(
                                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                        leading: CircleAvatar(
                                          backgroundColor: AppColors.success.withAlpha(26),
                                          child: const Icon(Icons.check_circle, color: AppColors.success),
                                        ),
                                        title: Text(t['company_name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                                        subtitle: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const SizedBox(height: 4),
                                            Text('Вакансия: ${t['vacancy_title']}', style: const TextStyle(fontSize: 12)),
                                            Text('Оператор: ${t['operator_login']}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                                          ],
                                        ),
                                        trailing: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text('+ ${t['commission_amount'].toInt()} ₽', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.success)),
                                            const SizedBox(height: 4),
                                            Text(dateStr, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                  childCount: _viewModel.transactions.length,
                                ),
                              ),
                        ],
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