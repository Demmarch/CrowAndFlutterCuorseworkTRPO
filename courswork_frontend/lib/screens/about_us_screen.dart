import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('О компании'),
        backgroundColor: AppColors.background,
        scrolledUnderElevation: 0, // Убирает тень при скролле (Material 3)
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Декоративная иконка (вместо логотипа)
            Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.business_center_rounded, 
                  size: 80, 
                  color: AppColors.accent
                ),
              ),
            ),
            const SizedBox(height: 32),
            
            // Заголовок и миссия
            const Text(
              'Бюро «Перспектива»',
              style: TextStyle(
                fontSize: 28, 
                fontWeight: FontWeight.bold, 
                color: Colors.black87
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Мы — современная платформа для поиска работы и подбора персонала. '
              'Наша главная цель — соединять талантливых специалистов с лучшими компаниями, '
              'создавая идеальные условия для карьерного роста и развития бизнеса.',
              style: TextStyle(fontSize: 16, color: Colors.black54, height: 1.5),
            ),
            const SizedBox(height: 32),
            
            // Блок выдуманной статистики
            Row(
              children: [
                _buildStatCard('10 000+', 'Вакансий'),
                const SizedBox(width: 12),
                _buildStatCard('5 000+', 'Компаний'),
                const SizedBox(width: 12),
                _buildStatCard('98%', 'Успеха'),
              ],
            ),
            const SizedBox(height: 32),
            
            // Блок преимуществ
            const Text(
              'Почему выбирают нас?', 
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)
            ),
            const SizedBox(height: 20),
            _buildAdvantageRow(
              Icons.speed_rounded, 
              'Быстрый поиск', 
              'Наши умные алгоритмы моментально подбирают наиболее подходящие вакансии и кандидатов.'
            ),
            const SizedBox(height: 16),
            _buildAdvantageRow(
              Icons.security_rounded, 
              'Надежность', 
              'Все работодатели проходят строгую модерацию. Ваши личные данные в безопасности.'
            ),
            const SizedBox(height: 16),
            _buildAdvantageRow(
              Icons.support_agent_rounded, 
              'Поддержка 24/7', 
              'Наши специалисты всегда готовы ответить на ваши вопросы и помочь с платформой.'
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Виджет карточки статистики
  Widget _buildStatCard(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
        decoration: BoxDecoration(
          color: AppColors.secondaryBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value, 
              style: const TextStyle(
                fontSize: 20, 
                fontWeight: FontWeight.bold, 
                color: AppColors.accent
              )
            ),
            const SizedBox(height: 6),
            Text(
              label, 
              style: const TextStyle(fontSize: 13, color: Colors.black54)
            ),
          ],
        ),
      ),
    );
  }

  // Виджет строки преимущества
  Widget _buildAdvantageRow(IconData icon, String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.accent, size: 32),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title, 
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
              ),
              const SizedBox(height: 6),
              Text(
                desc, 
                style: const TextStyle(fontSize: 14, color: Colors.black54, height: 1.4)
              ),
            ],
          ),
        )
      ],
    );
  }
}