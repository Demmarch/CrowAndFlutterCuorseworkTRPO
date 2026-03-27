import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import '../widgets/custom_header.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ApiService _apiService = ApiService();
  bool _isLoading = true;
  bool _isSaving = false;
  Map<String, dynamic>? _profileData;

  // Контроллеры для полей
  final TextEditingController _emailCtrl = TextEditingController();
  // Для соискателя
  final TextEditingController _lastNameCtrl = TextEditingController();
  final TextEditingController _firstNameCtrl = TextEditingController();
  final TextEditingController _middleNameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  // Для работодателя
  final TextEditingController _companyNameCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await _apiService.getProfile();
      setState(() {
        _profileData = data;
        _emailCtrl.text = data['email'] ?? '';
        
        if (data['role'] == 'applicant') {
          _lastNameCtrl.text = data['last_name'] ?? '';
          _firstNameCtrl.text = data['first_name'] ?? '';
          _middleNameCtrl.text = data['middle_name'] ?? '';
          _phoneCtrl.text = data['phone'] ?? '';
        } else if (data['role'] == 'employer') {
          _companyNameCtrl.text = data['company_name'] ?? '';
          _addressCtrl.text = data['address'] ?? '';
          _phoneCtrl.text = data['phone'] ?? '';
          _descCtrl.text = data['description'] ?? '';
        }
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Ошибка: $e')));
      }
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isSaving = true);
    
    Map<String, dynamic> updateData = {'email': _emailCtrl.text.trim()};
    
    if (_profileData!['role'] == 'applicant') {
      updateData['last_name'] = _lastNameCtrl.text.trim();
      updateData['first_name'] = _firstNameCtrl.text.trim();
      updateData['middle_name'] = _middleNameCtrl.text.trim();
      updateData['phone'] = _phoneCtrl.text.trim();
    } else if (_profileData!['role'] == 'employer') {
      updateData['company_name'] = _companyNameCtrl.text.trim();
      updateData['address'] = _addressCtrl.text.trim();
      updateData['phone'] = _phoneCtrl.text.trim();
      updateData['description'] = _descCtrl.text.trim();
    }

    try {
      bool success = await _apiService.updateProfile(updateData);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(success ? 'Изменения сохранены' : 'Ошибка сохранения'),
            backgroundColor: success ? AppColors.success : AppColors.error,
          ),
        );
      }
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: SelectableText('Ошибка: $e')));
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _logout(BuildContext context) async {
    await ApiService().logout();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(context, '/welcome', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.secondaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            const CustomHeader(
              showSearch: false,
              showProfileButton: false,
              showLogoutButton: true,
            ),
            
            Expanded(
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                : _buildProfileContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent() {
    final role = _profileData!['role'];
    final login = _profileData!['login'];

    // Если роль - сотрудник (не applicant и не employer), показываем заглушку
    if (role != 'applicant' && role != 'employer') {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.admin_panel_settings, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              Text('Учетная запись: $login', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'Редактирование данных для сотрудников доступно только в панели администрирования.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout),
                label: const Text('Выйти из системы'),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.error, foregroundColor: Colors.white),
              )
            ],
          ),
        ),
      );
    }

    // Форма для соискателей и работодателей
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha:0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.accent,
                  child: Icon(Icons.person, size: 30, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Логин: $login', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(role == 'applicant' ? 'Соискатель' : 'Работодатель', style: const TextStyle(color: Colors.grey)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            // Общие поля
            _buildTextField('Email', _emailCtrl),

            // Специфичные поля
            if (role == 'applicant') ...[
              _buildTextField('Фамилия', _lastNameCtrl),
              _buildTextField('Имя', _firstNameCtrl),
              _buildTextField('Отчество', _middleNameCtrl),
              _buildTextField('Телефон', _phoneCtrl),
            ] else if (role == 'employer') ...[
              _buildTextField('Название компании', _companyNameCtrl),
              _buildTextField('Телефон', _phoneCtrl),
              _buildTextField('Адрес', _addressCtrl),
              _buildTextField('Описание компании', _descCtrl, maxLines: 3),
            ],

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isSaving 
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Подтвердить изменения', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: AppColors.secondaryBackground,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}