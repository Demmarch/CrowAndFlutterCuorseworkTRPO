import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // ВАЖНО: Если тестируешь на Android-эмуляторе, используй 10.0.2.2 вместо localhost/127.0.0.1
  // Для iOS-симулятора или Windows-сборки оставь http://127.0.0.1:8080
  static const String baseUrl = 'http://127.0.0.1:8080/api';

  // Вспомогательный метод для получения сохраненного токена
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token');
  }

  // Вспомогательный метод для формирования заголовков
  Future<Map<String, String>> _getHeaders({bool requiresAuth = false}) async {
    final headers = {'Content-Type': 'application/json'};
    if (requiresAuth) {
      final token = await getToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  // 1. Авторизация
  Future<Map<String, dynamic>> login(String login, String password) async {
    print("Login try");
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'login': login,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Сохраняем токен (в нашем случае это роль)
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('auth_token', data['token']);
        await prefs.setString('user_role', data['role']);
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'error': response.body};
      }
    } catch (e) {
      print("Error: $e");
      return {'success': false, 'error': e.toString()};
    }
  }

  // 2. Регистрация соискателя
  Future<Map<String, dynamic>> registerApplicant({
    required String login,
    required String email,
    required String password,
    required String firstName,
    required String lastName,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register/applicant'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'login': login,
          'email': email,
          'password': password,
          'first_name': firstName,
          'last_name': lastName,
        }),
      );

      if (response.statusCode == 201) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        return {'success': false, 'error': response.body};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // 3. Регистрация работодателя
  Future<Map<String, dynamic>> registerEmployer({
    required String login,
    required String email,
    required String password,
    required String companyName,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register/employer'),
        headers: await _getHeaders(),
        body: jsonEncode({
          'login': login,
          'email': email,
          'password': password,
          'company_name': companyName,
        }),
      );

      if (response.statusCode == 201) {
        return {'success': true, 'data': jsonDecode(response.body)};
      } else {
        return {'success': false, 'error': response.body};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  // 4. Получение вакансий
  Future<List<dynamic>> getVacancies() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/vacancies'),
        headers: await _getHeaders(requiresAuth: true),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Ошибка загрузки вакансий: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Ошибка сети: $e');
    }
  }

  // 5. Получение соискателей
  Future<List<dynamic>> getApplicants() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/applicants'),
        headers: await _getHeaders(requiresAuth: true),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Ошибка загрузки соискателей: ${response.body}');
      }
    } catch (e) {
      throw Exception('Ошибка сети: $e');
    }
  }

  // 6. Выход (Очистка локальных данных)
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_role');
  }
}