// lib/screens/auth_screen.dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = false; 
  String _selectedRole = 'applicant'; 
  bool _isAgreed = false; 

  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _companyController = TextEditingController();

  bool _isArgsSet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isArgsSet) {
      final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      if (args != null) {
        setState(() {
          if (args.containsKey('isLogin')) _isLogin = args['isLogin'];
          if (args.containsKey('role')) _selectedRole = args['role'];
          
          // Дополнительная проверка при инициализации:
          // Если извне передали role: 'employee', принудительно ставим isLogin = true
          if (_selectedRole == 'employee') {
            _isLogin = true;
          }
        });
      }
      _isArgsSet = true;
    }
  }

  void _setAuthMode(bool isLogin) {
    if (!isLogin && _selectedRole == 'employee') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Аккаунты сотрудников может создавать только администратор сайта.'),
          backgroundColor: Colors.orange, // Оранжевый цвет предупреждения
        ),
      );
      return; // Прерываем выполнение, режим не меняем
    }
    
    setState(() {
      _isLogin = isLogin;
    });
  }

  // ОБНОВЛЕНО: При выборе сотрудника принудительно перекидываем на Вход
  void _setRole(String role) {
    setState(() {
      _selectedRole = role;
      if (role == 'employee' && !_isLogin) {
        _isLogin = true; // Сбрасываем на Вход
      }
    });
  }

  Future<void> _submit() async {
    if (!_isLogin && !_isAgreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Необходимо согласие с условиями обработки данных'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    Map<String, dynamic> result;

    if (_isLogin) {
      result = await _apiService.login(
        _loginController.text.trim(),
        _passwordController.text.trim(),
      );
    } else {
      if (_selectedRole == 'applicant' || _selectedRole == 'employee') {
        result = await _apiService.registerApplicant(
          login: _loginController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
        );
      } else {
        result = await _apiService.registerEmployer(
          login: _loginController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          companyName: _companyController.text.trim(),
        );
      }

      if (result['success'] == true) {
        result = await _apiService.login(
          _loginController.text.trim(),
          _passwordController.text.trim(),
        );
      }
    }

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });

    if (result['success'] == true) {
      Navigator.pushReplacementNamed(context, '/main');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка: ${result['error']}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isPassword = false, String hint = ''}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            obscureText: isPassword,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.black.withOpacity(0.3)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.accent, width: 2),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.accent, 
      body: SafeArea(
        child: Column(
          children: [
            // 1. Прозрачный Хедер
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const Text(
                    'ПЕРСПЕКТИВА',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Icon(Icons.business_center_outlined, color: Colors.white, size: 28),
                  ),
                ],
              ),
            ),

            // 2. Центральная карточка
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 787, 
                    ),
                    child: Card(
                      color: Colors.white,
                      elevation: 0, 
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(40), 
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 60.0, vertical: 48.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min, 
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'ДОБРО ПОЖАЛОВАТЬ!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 32),

                            // Переключатель Ролей (Я - ...)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text('Я - ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                                const SizedBox(width: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.secondaryBackground,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.all(4),
                                  child: Row(
                                    children: [
                                      _RoleTab(
                                        title: 'Соискатель',
                                        isSelected: _selectedRole == 'applicant',
                                        onTap: () => _setRole('applicant'),
                                      ),
                                      _RoleTab(
                                        title: 'Работодатель',
                                        isSelected: _selectedRole == 'employer',
                                        onTap: () => _setRole('employer'),
                                      ),
                                      _RoleTab(
                                        title: 'Сотрудник',
                                        isSelected: _selectedRole == 'employee',
                                        onTap: () => _setRole('employee'),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),

                            // Переключатель Вход | Регистрация
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                GestureDetector(
                                  onTap: () => _setAuthMode(true),
                                  child: Text(
                                    'Вход',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: _isLogin ? FontWeight.bold : FontWeight.normal,
                                      color: _isLogin ? AppColors.accent : Colors.black54,
                                    ),
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                                  child: Text('|', style: TextStyle(fontSize: 18, color: Colors.black54)),
                                ),
                                GestureDetector(
                                  onTap: () => _setAuthMode(false),
                                  child: Text(
                                    'Регистрация',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: !_isLogin ? FontWeight.bold : FontWeight.normal,
                                      // ОБНОВЛЕНО: Делаем цвет "выключенным" (серым), если выбран сотрудник
                                      color: _selectedRole == 'employee' 
                                          ? Colors.grey.shade400 
                                          : (!_isLogin ? AppColors.accent : Colors.black54),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 32),

                            // Динамические поля ввода
                            _buildTextField('Логин', _loginController, hint: 'ivan123'),
                            
                            if (!_isLogin) 
                              _buildTextField('Email', _emailController, hint: 'ivan123@gmail.com'),
                            
                            if (!_isLogin) ...[
                              if (_selectedRole == 'applicant' || _selectedRole == 'employee') ...[
                                _buildTextField('Имя', _firstNameController, hint: 'Иван'),
                                _buildTextField('Фамилия', _lastNameController, hint: 'Иванов'),
                              ] else if (_selectedRole == 'employer') ...[
                                _buildTextField('Название компании', _companyController, hint: 'ООО Ромашка'),
                              ],
                            ],

                            _buildTextField('Пароль', _passwordController, isPassword: true, hint: '••••••••••'),

                            if (!_isLogin) ...[
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: _isAgreed,
                                      onChanged: (value) {
                                        setState(() {
                                          _isAgreed = value ?? false;
                                        });
                                      },
                                      activeColor: AppColors.accent,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                      side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      'Я согласен с условиями обработки персональных\nданных и офертой',
                                      style: TextStyle(fontSize: 14, color: Colors.black87, height: 1.3),
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            const SizedBox(height: 32),

                            // Кнопка отправки
                            _isLoading
                                ? const Center(child: CircularProgressIndicator())
                                : SizedBox(
                                    height: 56,
                                    child: ElevatedButton(
                                      onPressed: _submit,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.accent,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        elevation: 0,
                                      ),
                                      child: Text(
                                        _isLogin ? 'Войти' : 'Зарегистрироваться',
                                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),

                            // ОБНОВЛЕНО: Прячем нижнюю надпись, если выбран сотрудник
                            if (_selectedRole != 'employee') ...[
                              const SizedBox(height: 24),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _isLogin ? 'Нет аккаунта? ' : 'Уже есть аккаунт? ',
                                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                                  ),
                                  GestureDetector(
                                    onTap: () => _setAuthMode(!_isLogin),
                                    child: Text(
                                      _isLogin ? 'Зарегистрироваться' : 'Войти',
                                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.accent),
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              // Добавляем отступ вниз, чтобы карточка не казалась обрузанной, когда текст скрыт
                              const SizedBox(height: 24),
                            ]
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Вспомогательный виджет для "Таблетки" выбора роли
class _RoleTab extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleTab({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? [BoxShadow(color: Colors.black, blurRadius: 4, offset: const Offset(0, 2))]
              : [],
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w500 : FontWeight.normal,
            color: isSelected ? AppColors.accent : Colors.black54,
          ),
        ),
      ),
    );
  }
}