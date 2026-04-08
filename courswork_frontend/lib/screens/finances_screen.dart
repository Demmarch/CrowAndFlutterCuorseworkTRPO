import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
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

  // pdf отчёт
  Future<void> _generateAndPrintPdf() async {
    final doc = pw.Document();

    // Автоматически скачиваем шрифт Roboto для поддержки русских букв
    final fontRegular = await PdfGoogleFonts.robotoRegular();
    final fontBold = await PdfGoogleFonts.robotoBold();

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Финансовый отчет бюро "Перспектива"',
                style: pw.TextStyle(font: fontBold, fontSize: 24),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'Общая выручка: ${_viewModel.totalRevenue.toInt()} руб.',
                style: pw.TextStyle(font: fontRegular, fontSize: 16),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Выручка за текущий месяц: ${_viewModel.thisMonthRevenue.toInt()} руб.',
                style: pw.TextStyle(font: fontRegular, fontSize: 16),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'История оплаченных сделок:',
                style: pw.TextStyle(font: fontBold, fontSize: 18),
              ),
              pw.SizedBox(height: 10),

              // Генерируем красивую таблицу со сделками
              pw.TableHelper.fromTextArray(
                headers: [
                  'Компания',
                  'Вакансия',
                  'Оператор',
                  'Комиссия',
                  'Дата',
                ],
                data: _viewModel.transactions.map((t) {
                  // Парсим дату для PDF
                  String dateStr = t['payment_date'] ?? '';
                  if (dateStr.isNotEmpty) {
                    try {
                      final date = DateTime.parse(dateStr.replaceAll(' ', 'T'));
                      dateStr =
                          '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
                    } catch (_) {}
                  }
                  return [
                    t['company_name'] ?? '',
                    t['vacancy_title'] ?? '',
                    t['operator_login'] ?? '',
                    '${(t['commission_amount'] ?? 0).toInt()} руб.',
                    dateStr,
                  ];
                }).toList(),
                headerStyle: pw.TextStyle(font: fontBold),
                cellStyle: pw.TextStyle(font: fontRegular),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.grey300,
                ),
                border: pw.TableBorder.all(color: PdfColors.grey400),
              ),
            ],
          );
        },
      ),
    );

    // Вызываем системное окно печати / сохранения в PDF
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'finance_report.pdf',
    );
  }

  // Виджет красивой карточки с суммой
  Widget _buildSummaryCard(
    String title,
    double amount,
    Color color,
    IconData icon,
  ) {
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
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${amount.toInt()} ₽',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: color,
              ),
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
          floatingActionButton: _viewModel.currentUserRole == 'owner'
              ? FloatingActionButton.extended(
                  onPressed: _generateAndPrintPdf,
                  backgroundColor: AppColors.accent,
                  icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                  label: const Text(
                    'Отчет',
                    style: TextStyle(color: Colors.white),
                  ),
                )
              : null,
          body: Column(
            children: [
              const CustomHeader(showSearch: false, showProfileButton: true),
              Expanded(
                child: _viewModel.isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                        ),
                      )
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
                                    _buildSummaryCard(
                                      'ВЫРУЧКА ЗА МЕСЯЦ',
                                      _viewModel.thisMonthRevenue,
                                      Colors.blue.shade700,
                                      Icons.calendar_month,
                                    ),
                                    const SizedBox(width: 12),
                                    _buildSummaryCard(
                                      'ОБЩАЯ ВЫРУЧКА',
                                      _viewModel.totalRevenue,
                                      AppColors.success,
                                      Icons.account_balance_wallet,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // БЛОК 2: Заголовок истории
                            const SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16.0,
                                  vertical: 8.0,
                                ),
                                child: Text(
                                  'История поступлений',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),

                            // БЛОК 3: Список транзакций
                            _viewModel.transactions.isEmpty
                                ? const SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.all(32.0),
                                      child: Center(
                                        child: Text(
                                          'Оплаченных сделок пока нет',
                                        ),
                                      ),
                                    ),
                                  )
                                : SliverList(
                                    delegate: SliverChildBuilderDelegate((
                                      context,
                                      index,
                                    ) {
                                      final t = _viewModel.transactions[index];

                                      // Форматирование даты
                                      String dateStr = t['payment_date'] ?? '';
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
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 6,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: ListTile(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 8,
                                              ),
                                          leading: CircleAvatar(
                                            backgroundColor: AppColors.success
                                                .withAlpha(26),
                                            child: const Icon(
                                              Icons.check_circle,
                                              color: AppColors.success,
                                            ),
                                          ),
                                          title: Text(
                                            t['company_name'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          subtitle: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const SizedBox(height: 4),
                                              Text(
                                                'Вакансия: ${t['vacancy_title']}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                ),
                                              ),
                                              Text(
                                                'Оператор: ${t['operator_login']}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                          trailing: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                '+ ${t['commission_amount'].toInt()} ₽',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                  color: AppColors.success,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                dateStr,
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }, childCount: _viewModel.transactions.length),
                                  ),
                          ],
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
