// lib/widgets/custom_header.dart
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../services/api_service.dart';

class CustomHeader extends StatelessWidget {
  final bool showSearch;
  final bool showProfileButton;
  final bool showLogoutButton;
  final TextEditingController? searchController;
  final Function(String)? onSearch;
  final VoidCallback? onFilterTap;

  final bool showToggle;
  final int currentSearchMode; // 0 = Левая вкладка, 1 = Правая вкладка
  final Function(int)? onSearchModeChanged;
  
  // Добавляем динамические названия для вкладок
  final String toggleLabel0;
  final String toggleLabel1;

  const CustomHeader({
    super.key,
    this.showSearch = false,
    this.showProfileButton = true,
    this.showLogoutButton = false,
    this.searchController,
    this.onSearch,
    this.onFilterTap,

    this.showToggle = false,
    this.currentSearchMode = 0,
    this.onSearchModeChanged,
    this.toggleLabel0 = 'По соискателям', // Значение по умолчанию
    this.toggleLabel1 = 'По резюме',      // Значение по умолчанию
  });

  void _logout(BuildContext context) async {
    await ApiService().logout();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/welcome', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ВЕРХНЯЯ ЧАСТЬ: Логотип и кнопки
          Row(
            children: [
              const Icon(Icons.business_center, color: AppColors.accent, size: 28),
              const SizedBox(width: 8),
              const Text(
                'Перспектива',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
              const Spacer(),
              
              // Кнопка Личного кабинета
              if (showProfileButton)
                IconButton(
                  icon: const Icon(Icons.account_circle, color: AppColors.accent, size: 32),
                  onPressed: () => Navigator.pushNamed(context, '/profile'),
                ),
                
              // Кнопка Выхода (Для страницы профиля)
              if (showLogoutButton)
                IconButton(
                  icon: const Icon(Icons.logout, color: AppColors.error, size: 28),
                  tooltip: 'Выйти',
                  onPressed: () => _logout(context),
                ),
            ],
          ),
          
          // НИЖНЯЯ ЧАСТЬ: Поиск и фильтры (если включены)
          if (showSearch) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: searchController,
                    onChanged: onSearch,
                    decoration: InputDecoration(
                      hintText: 'Поиск...',
                      prefixIcon: const Icon(Icons.search, color: Colors.grey),
                      filled: true,
                      fillColor: AppColors.secondaryBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.tune, color: Colors.white),
                    onPressed: onFilterTap,
                  ),
                ),
              ],
            ),
          ],
          // ПЕРЕКЛЮЧАТЕЛЬ РЕЖИМА ПОИСКА С ДИНАМИЧЕСКИМИ ТЕКСТАМИ
          if (showToggle) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: 0, label: Text(toggleLabel0, style: const TextStyle(fontSize: 13))),
                    ButtonSegment(value: 1, label: Text(toggleLabel1, style: const TextStyle(fontSize: 13))),
                  ],
                  selected: {currentSearchMode},
                  onSelectionChanged: (Set<int> newSelection) {
                    if (onSearchModeChanged != null) {
                      onSearchModeChanged!(newSelection.first);
                    }
                  },
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> states) {
                      if (states.contains(WidgetState.selected)) return AppColors.accent.withValues(alpha: 0.1);
                      return Colors.transparent;
                    }),
                    foregroundColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> states) {
                      if (states.contains(WidgetState.selected)) return AppColors.accent;
                      return Colors.black87;
                    }),
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}