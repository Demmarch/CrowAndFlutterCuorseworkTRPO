import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../models/vacancy.dart';
import '../viewmodels/vacancies_viewmodel.dart';
import '../services/api_service.dart';
import '../widgets/custom_header.dart';

class VacanciesScreen extends StatefulWidget {
  const VacanciesScreen({super.key});

  @override
  State<VacanciesScreen> createState() => _VacanciesScreenState();
}

class _VacanciesScreenState extends State<VacanciesScreen> {
  final VacanciesViewModel _viewModel = VacanciesViewModel();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Запускаем первичную загрузку
    _viewModel.initLoad();
    
    // Слушатель скролла для ленивой загрузки (подгружаем за 200 пикселей до конца)
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
        _viewModel.loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  // Логика отклика на вакансию
  void _showApplyModal(BuildContext context, Vacancy vacancy) async {
    final api = ApiService();
    
    // Показываем крутилку загрузки поверх экрана, пока проверяем резюме
    showDialog(
      context: context, 
      barrierDismissible: false,
      builder: (c) => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
    );
    
    try {
      // Получаем список резюме пользователя
      final cvs = await api.getMyCvs();
      
      // Закрываем крутилку загрузки
      if (mounted) Navigator.pop(context);

      if (cvs.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('У вас нет активных резюме. Создайте его в профиле.'), 
              backgroundColor: AppColors.error
            ),
          );
        }
        return;
      }

      // Показываем модальное окно (BottomSheet) с выбором резюме
      if (mounted) {
        showModalBottomSheet(
          context: context,
          backgroundColor: AppColors.background,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (context) {
            return Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Отклик на: ${vacancy.title}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  const Text('Выберите резюме для отправки:', style: TextStyle(color: Colors.black54)),
                  const SizedBox(height: 12),
                  // Список резюме
                  Expanded(
                    flex: 0,
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: cvs.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        return ListTile(
                          leading: const Icon(Icons.description, color: AppColors.accent),
                          title: Text(cvs[index]['title'], style: const TextStyle(fontWeight: FontWeight.w500)),
                          tileColor: AppColors.secondaryBackground,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          onTap: () async {
                            Navigator.pop(context); // Закрываем модалку
                            
                            // Отправляем отклик
                            bool success = await api.applyToVacancy(vacancy.id, cvs[index]['id']);
                            
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(success ? 'Отклик успешно отправлен!' : 'Ошибка отклика (или вы уже откликались)'),
                                  backgroundColor: success ? AppColors.success : AppColors.error,
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            );
          }
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Закрываем лоадер в случае ошибки
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка сервера: $e'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _showFilterModal(BuildContext context) {
    // Создаем копию текущего фильтра, чтобы изменения применялись только по кнопке "Применить"
    final tempFilter = VacancyFilter()
      ..selectedActivityTypes = List.from(_viewModel.currentFilter.selectedActivityTypes)
      ..selectedStatuses = List.from(_viewModel.currentFilter.selectedStatuses)
      ..minSalary = _viewModel.currentFilter.minSalary
      ..maxSalary = _viewModel.currentFilter.maxSalary
      ..createdAfter = _viewModel.currentFilter.createdAfter;

    final minController = TextEditingController(text: tempFilter.minSalary?.toString() ?? '');
    final maxController = TextEditingController(text: tempFilter.maxSalary?.toString() ?? '');

    // Определение периодов для Dropdown
    final Map<String, DateTime?> dateOptions = {
      'За всё время': null,
      'За сутки': DateTime.now().subtract(const Duration(days: 1)),
      'За неделю': DateTime.now().subtract(const Duration(days: 7)),
      'За месяц': DateTime.now().subtract(const Duration(days: 30)),
    };
    
    // Ищем текущее выбранное значение для Dropdown
    String selectedDateOption = 'За всё время';
    if (tempFilter.createdAfter != null) {
      if (DateTime.now().difference(tempFilter.createdAfter!).inDays <= 1) selectedDateOption = 'За сутки';
      else if (DateTime.now().difference(tempFilter.createdAfter!).inDays <= 7) selectedDateOption = 'За неделю';
      else selectedDateOption = 'За месяц';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Позволяет модалке занимать больше места при открытой клавиатуре
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              // Padding снизу для клавиатуры
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 24, right: 24, top: 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Фильтры', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                        CloseButton(),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 1. ТИП АКТИВНОСТИ (Динамический из БД)
                    if (_viewModel.availableActivityTypes.isNotEmpty) ...[
                      const Text('Тип занятости', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: _viewModel.availableActivityTypes.map((type) {
                          final isSelected = tempFilter.selectedActivityTypes.contains(type);
                          return FilterChip(
                            label: Text(type),
                            selected: isSelected,
                            selectedColor: AppColors.accent.withOpacity(0.2),
                            checkmarkColor: AppColors.accent,
                            onSelected: (bool selected) {
                              setModalState(() {
                                selected 
                                  ? tempFilter.selectedActivityTypes.add(type)
                                  : tempFilter.selectedActivityTypes.remove(type);
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // 2. ЗАРПЛАТА
                    const Text('Зарплата (руб.)', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: minController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'От',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onChanged: (val) => tempFilter.minSalary = int.tryParse(val),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextField(
                            controller: maxController,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              labelText: 'До',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            onChanged: (val) => tempFilter.maxSalary = int.tryParse(val),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 3. ДАТА СОЗДАНИЯ
                    const Text('Дата публикации', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: selectedDateOption,
                          items: dateOptions.keys.map((String key) {
                            return DropdownMenuItem<String>(
                              value: key,
                              child: Text(key),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            setModalState(() {
                              selectedDateOption = newValue!;
                              tempFilter.createdAfter = dateOptions[newValue];
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 4. СТАТУС (ПОКАЗЫВАЕМ ТОЛЬКО ЕСЛИ РОЛЬ НЕ СОИСКАТЕЛЬ)
                    if (_viewModel.userRole != 'applicant') ...[
                      const Text('Статус вакансии', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['draft', 'active', 'closed', 'archived'].map((status) {
                          final isSelected = tempFilter.selectedStatuses.contains(status);
                          // Перевод для красивого отображения
                          String localizedStatus = status;
                          switch(status) {
                            case 'draft': localizedStatus = 'Черновик'; break;
                            case 'active': localizedStatus = 'Активна'; break;
                            case 'closed': localizedStatus = 'Закрыта'; break;
                            case 'archived': localizedStatus = 'В архиве'; break;
                          }
                          return FilterChip(
                            label: Text(localizedStatus),
                            selected: isSelected,
                            selectedColor: AppColors.accent.withOpacity(0.2),
                            checkmarkColor: AppColors.accent,
                            onSelected: (bool selected) {
                              setModalState(() {
                                selected 
                                  ? tempFilter.selectedStatuses.add(status)
                                  : tempFilter.selectedStatuses.remove(status);
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // КНОПКИ ДЕЙСТВИЙ
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              _viewModel.applyFilters(VacancyFilter()); // Сброс
                              Navigator.pop(context);
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Сбросить', style: TextStyle(color: Colors.black87)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              _viewModel.applyFilters(tempFilter); // Применение
                              Navigator.pop(context);
                            },
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: AppColors.accent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Применить'),
                          ),
                        ),
                      ],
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

  // Адаптивное диалоговое окно с полным описанием (Web + Mobile)
  void _showVacancyDetailsDialog(BuildContext context, Vacancy vac) {
    // Подготавливаем форматированные данные (как в карточке)
    String salaryStr = vac.salaryMin > 0 && vac.salaryMax > 0 
        ? '${vac.salaryMin} - ${vac.salaryMax} руб.' 
        : (vac.salaryMin > 0 ? 'от ${vac.salaryMin} руб.' : 'Зарплата не указана');

    String formattedDate = vac.createdAt;
    try {
      if (vac.createdAt.isNotEmpty) {
        DateTime date = DateTime.parse(vac.createdAt.replaceAll(' ', 'T'));
        formattedDate = '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
      } else {
        formattedDate = 'Неизвестно';
      }
    } catch (_) {}

    Color statusColor = vac.status == 'active' ? AppColors.success 
                      : (vac.status == 'closed' ? AppColors.error 
                      : (vac.status == 'draft' ? Colors.orange : Colors.grey.shade600));

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: AppColors.background,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.all(16), // Отступы от краев экрана на мобилках
          child: ConstrainedBox(
            // МАГИЯ АДАПТИВНОСТИ: Ограничиваем ширину для Web/Desktop (макс 600px)
            // На Android оно просто займет доступную ширину.
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 800),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Шапка: Название и кнопка закрытия
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          vac.title,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, height: 1.2),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  
                  // Зарплата
                  Text(
                    salaryStr,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.success),
                  ),
                  const SizedBox(height: 16),

                  // Плашки (Компания, Тип, Статус)
                  Wrap(
                    spacing: 8, 
                    runSpacing: 8, 
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: AppColors.secondaryBackground, borderRadius: BorderRadius.circular(8)),
                        child: Text(vac.companyName, style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey.shade800)),
                      ),
                      if (vac.activityType.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                          child: Text(vac.activityType, style: const TextStyle(fontWeight: FontWeight.w500, color: AppColors.accent)),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1), 
                          border: Border.all(color: statusColor.withOpacity(0.3)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(vac.localizedStatus, style: TextStyle(fontWeight: FontWeight.bold, color: statusColor)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  
                  const Divider(),
                  const SizedBox(height: 12),
                  const Text('Описание вакансии', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),

                  // Полное описание (Скроллируемое, чтобы не вылезло за экран на маленьких телефонах)
                  Flexible(
                    child: SingleChildScrollView(
                      child: Text(
                        vac.description,
                        style: const TextStyle(fontSize: 15, color: Colors.black87, height: 1.5),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 12),
                  
                  Text('Опубликовано: $formattedDate', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                  const SizedBox(height: 24),

                  // Большая кнопка отклика
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () {
                        // Сначала закрываем окно деталей
                        Navigator.pop(context);
                        // Затем открываем модалку с выбором резюме
                        _showApplyModal(context, vac);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Откликнуться', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Виджет карточки вакансии по макету Figma
  Widget _buildVacancyCard(Vacancy vac) {
    // Форматируем зарплату
    String salaryStr = vac.salaryMin > 0 && vac.salaryMax > 0 
        ? '${vac.salaryMin} - ${vac.salaryMax} руб.' 
        : (vac.salaryMin > 0.0 ? 'от ${vac.salaryMin} руб.' : 'Зарплата не указана');

    String formattedDate = vac.createdAt;
    try {
      if (vac.createdAt.isNotEmpty) {
        DateTime date = DateTime.parse(vac.createdAt.replaceAll(' ', 'T'));
        formattedDate = '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
      } else {
        formattedDate = 'Неизвестно';
      }
    } catch (e) {
      // Если распарсить не удалось, оставляем как есть
    }

    Color statusColor;
    switch (vac.status) {
      case 'active':
        statusColor = AppColors.success; // Зеленый
        break;
      case 'closed':
        statusColor = AppColors.error; // Красный
        break;
      case 'draft':
        statusColor = Colors.orange; // Оранжевый
        break;
      default:
        statusColor = Colors.grey.shade600; // Серый для архива и прочего
    }
        
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.secondaryBackground, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black,
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showVacancyDetailsDialog(context, vac), // Показываем полные детали по тапу на карточку
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Первый столбец: Инфа
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vac.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    salaryStr,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.success, // Наш зеленый цвет (0xFF21DB40)
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Название компании на фоне secondaryBackground
                  Wrap(
                    spacing: 8, // Отступ между плашками по горизонтали
                    runSpacing: 8, // Отступ по вертикали (если не влезет в одну строку)
                    children: [
                      // Плашка компании
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryBackground,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          vac.companyName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                      // Плашка типа активности
                      if (vac.activityType.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.accent, // Полупрозрачный фиолетовый фон
                            borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          vac.activityType,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.background, // Фиолетовый текст
                          ),
                        ),
                      ),
                      // Плашка статуса
                      // (Можно скрыть для соискателей, если не хочешь, чтобы они видели "Активна" на всех карточках,
                      // но для примера выводим всегда)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.1), 
                          border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          vac.localizedStatus, // Используем геттер из модели, который переводит на русский
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: statusColor, 
                          ),
                        ),
                      ),
                    
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    vac.description,
                    maxLines: 2, // Ограничение в 2 строки
                    overflow: TextOverflow.ellipsis, // Замена на 3 точки
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                    ),
                  ),
                  Row(
                    children: [
                      Icon(Icons.access_time_rounded, size: 14, color: Colors.grey.shade500),
                      const SizedBox(width: 4),
                      Text(
                        'Опубликовано: $formattedDate',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Второй столбец: Кнопка
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 8), 
                ElevatedButton(
                  onPressed: () => _showApplyModal(context, vac),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Откликнуться', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
         ],
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // AnimatedBuilder заменяет setState и перерисовывает интерфейс
    // только при вызове notifyListeners() в нашей ViewModel.
    return AnimatedBuilder(
      animation: _viewModel,
      builder: (context, child) {
        return Column(
          children: [
            // Хедер с поиском (Всегда на виду)
            CustomHeader(
              showSearch: true,
              showProfileButton: true,
              showLogoutButton: false,
              searchController: _searchController,
              onSearch: (value) => _viewModel.search(value.trim()),
              onFilterTap: () => _showFilterModal(context),
            ),

            // Список карточек
            Expanded(
              child: _viewModel.isLoading 
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : _viewModel.vacancies.isEmpty
                  ? const Center(child: Text('По вашему запросу ничего не найдено', style: TextStyle(color: Colors.black54)))
                  : RefreshIndicator(
                      onRefresh: _viewModel.initLoad, // Пулл-ту-рефреш сбрасывает данные и грузит заново
                      color: AppColors.accent,
                      child: ListView.builder(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(top: 8, bottom: 24),
                        // Добавляем +1 элемент, если идет ленивая загрузка
                        itemCount: _viewModel.vacancies.length + (_viewModel.isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          // Если дошли до конца и грузим еще — показываем лоадер
                          if (index == _viewModel.vacancies.length) {
                            return const Padding(
                              padding: EdgeInsets.all(16.0),
                              child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
                            );
                          }
                          
                          // Рисуем карточку
                          final vac = _viewModel.vacancies[index];
                          return _buildVacancyCard(vac);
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