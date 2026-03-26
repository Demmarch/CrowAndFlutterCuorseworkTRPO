import 'package:flutter/material.dart';
import 'theme/app_colors.dart';
import 'screens/welcome_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/main_screen.dart';
import 'screens/about_us_screen.dart';

void main() {
  runApp(const PerspektivaApp());
}

class PerspektivaApp extends StatelessWidget {
  const PerspektivaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Перспектива',
      debugShowCheckedModeBanner: false, // Убираем ленточку Debug
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.light(
          primary: AppColors.accent,
          surface: AppColors.background,
          error: AppColors.error,
        ),
        useMaterial3: true,
        // Глобальная настройка для всех ElevatedButton в приложении
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      initialRoute: '/welcome',
      routes: {
        '/welcome': (context) => const WelcomeScreen(),
        '/about': (context) => const AboutUsScreen(),
        '/auth': (context) => const AuthScreen(),
        '/main': (context) => const MainScreen(),
      },
    );
  }
}