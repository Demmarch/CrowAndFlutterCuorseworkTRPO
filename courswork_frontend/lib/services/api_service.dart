import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class HttpResponseException implements Exception {
  final http.Response response;
  HttpResponseException(this.response);

  @override
  String toString() => 'Ошибка сервера: ${response.statusCode} - ${response.body}';
}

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

  // Авторизация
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
  Future<List<dynamic>> getVacancies({int limit = 30, int offset = 0, String search = ""}) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/vacancies?limit=$limit&offset=$offset&search=$search'),
        headers: await _getHeaders(requiresAuth: true),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw HttpResponseException(response);
      }
    } on HttpResponseException catch (e) {
      print('Код ошибки: ${e.response.statusCode}');
      print('Тело ответа: ${e.response.body}');
      print('Хедеры: ${e.response.headers}');
      
      // Можно прокинуть ошибку дальше в UI (например, в BLoC или Provider)
      rethrow; 
      
    // Перехватываем остальные ошибки (например, нет интернета - SocketException)
    } catch (e) {
      // Здесь response нет, так как запрос вообще не дошел до сервера
      throw Exception('Ошибка сети: $e');
    }
  }

  // Получение резюме
  Future<List<dynamic>> getMyCvs() async {
    final response = await http.get(
      Uri.parse('$baseUrl/my-cvs'),
      headers: await _getHeaders(requiresAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки резюме');
  }

  Future<bool> createCv(Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/cvs'),
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode(data),
    );
    return response.statusCode == 201;
  }

  Future<bool> updateCv(int cvId, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/cvs/$cvId'),
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode(data),
    );
    return response.statusCode == 200;
  }

  // --- ОТКЛИКИ ---
  Future<List<dynamic>> getMyApplications() async {
    final response = await http.get(
      Uri.parse('$baseUrl/my-applications'),
      headers: await _getHeaders(requiresAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки откликов');
  }

  Future<bool> applyToVacancy(int vacancyId, int cvId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/apply'),
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode({'vacancy_id': vacancyId, 'cv_id': cvId}),
    );
    return response.statusCode == 201;
  }

  Future<List<Map<String, dynamic>>> getActivityTypes() async {
    final response = await http.get(
      Uri.parse('$baseUrl/activity-types'),
      headers: await _getHeaders(requiresAuth: true),
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return List<Map<String, dynamic>>.from(data);
    }
    throw Exception('Ошибка загрузки типов активности: ${response.body}');
  }

  Future<Map<String, dynamic>> getProfile() async {
    final response = await http.get(
      Uri.parse('$baseUrl/profile'),
      headers: await _getHeaders(requiresAuth: true),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    throw Exception('Ошибка загрузки профиля: ${response.body}');
  }

  // Обновление данных профиля
  Future<bool> updateProfile(Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/profile'),
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode(data),
    );
    return response.statusCode == 200;
  }

  // === МЕТОДЫ РАБОТОДАТЕЛЯ ===

  // 1. Свои вакансии
  Future<List<dynamic>> getMyVacancies() async {
    final response = await http.get(Uri.parse('$baseUrl/my-vacancies'), headers: await _getHeaders(requiresAuth: true));
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки ваших вакансий');
  }

  Future<bool> createVacancy(Map<String, dynamic> data) async {
    final response = await http.post(Uri.parse('$baseUrl/vacancies'), headers: await _getHeaders(requiresAuth: true), body: jsonEncode(data));
    return response.statusCode == 201;
  }

  Future<bool> updateVacancy(int id, Map<String, dynamic> data) async {
    final response = await http.put(Uri.parse('$baseUrl/vacancies/$id'), headers: await _getHeaders(requiresAuth: true), body: jsonEncode(data));
    return response.statusCode == 200;
  }

  // 2. Работа с соискателями
  // (Замени старый getApplicants, если он возвращал List<dynamic>, на этот)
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
      throw Exception('Сервер вернул ошибку 500: ${e.toString()}');
    }
  }

  Future<List<dynamic>> getApplicantCvs(int applicantId) async {
    final response = await http.get(Uri.parse('$baseUrl/applicants/$applicantId/cvs'), headers: await _getHeaders(requiresAuth: true));
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки резюме кандидата');
  }

  Future<bool> createOffer(int vacancyId, int cvId) async {
    final response = await http.post(Uri.parse('$baseUrl/offer'), headers: await _getHeaders(requiresAuth: true), body: jsonEncode({'vacancy_id': vacancyId, 'cv_id': cvId}));
    if (response.statusCode == 201) return true;
    throw Exception(response.body); // Прокидываем текст ошибки (например: "Уже откликнулся")
  }

  // 3. Отклики
  Future<List<dynamic>> getEmployerApplications() async {
    final response = await http.get(Uri.parse('$baseUrl/employer-applications'), headers: await _getHeaders(requiresAuth: true));
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки откликов');
  }

  Future<bool> updateApplicationStatus(int appId, String status) async {
    final response = await http.put(Uri.parse('$baseUrl/applications/$appId/status'), headers: await _getHeaders(requiresAuth: true), body: jsonEncode({'status': status}));
    return response.statusCode == 200;
  }

  // Получить все резюме (для поиска работодателем)
  Future<List<dynamic>> searchAllCvs(String query) async {
    final response = await http.get(
      Uri.parse('$baseUrl/search-cvs?search=$query'), 
      headers: await _getHeaders(requiresAuth: true)
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки базы резюме');
  }

  // МЕТОДЫ АДМИНИСТРИРОВАНИЯ

  Future<List<dynamic>> getEmployeesForAdmin() async {
    final response = await http.get(
      Uri.parse('$baseUrl/admin/users'), 
      headers: await _getHeaders(requiresAuth: true)
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки списка сотрудников');
  }

  Future<bool> adminUpdateUser(int userId, Map<String, dynamic> data) async {
    final response = await http.put(
      Uri.parse('$baseUrl/admin/users/$userId'), 
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode(data)
    );
    return response.statusCode == 200;
  }

  // === ERP: БАЗА КЛИЕНТОВ ===
  
  Future<List<dynamic>> getEmployersForErp() async {
    final response = await http.get(Uri.parse('$baseUrl/erp/employers'), headers: await _getHeaders(requiresAuth: true));
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки работодателей');
  }

  Future<List<dynamic>> getApplicantCvsForErp(int applicantId) async {
    final response = await http.get(Uri.parse('$baseUrl/erp/applicants/$applicantId/cvs'), headers: await _getHeaders(requiresAuth: true));
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки резюме');
  }

  Future<List<dynamic>> getEmployerVacanciesForErp(int employerId) async {
    final response = await http.get(Uri.parse('$baseUrl/erp/employers/$employerId/vacancies'), headers: await _getHeaders(requiresAuth: true));
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки вакансий');
  }

  // === СДЕЛКИ ===
  Future<List<dynamic>> getDeals() async {
    final response = await http.get(Uri.parse('$baseUrl/deals'), headers: await _getHeaders(requiresAuth: true));
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки сделок');
  }

  Future<List<dynamic>> getOffersForDeals() async {
    final response = await http.get(Uri.parse('$baseUrl/erp/offers-for-deals'), headers: await _getHeaders(requiresAuth: true));
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Ошибка загрузки офферов');
  }

  Future<bool> createDeal(int applicationId, double commission) async {
    final response = await http.post(
      Uri.parse('$baseUrl/deals'), 
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode({'application_id': applicationId, 'commission_amount': commission})
    );
    return response.statusCode == 201;
  }

  Future<bool> updateDealStatus(int dealId, String status) async {
    final response = await http.put(
      Uri.parse('$baseUrl/deals/$dealId/status'), 
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode({'status': status})
    );
    return response.statusCode == 200;
  }

  // === СПРАВОЧНИКИ (ERP) ===

  Future<bool> createActivityType(String name) async {
    final response = await http.post(
      Uri.parse('$baseUrl/erp/activity-types'), 
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode({'name': name})
    );
    return response.statusCode == 201;
  }

  Future<bool> updateActivityType(int id, String name) async {
    final response = await http.put(
      Uri.parse('$baseUrl/erp/activity-types/$id'), 
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode({'name': name})
    );
    return response.statusCode == 200;
  }

  // ФИНАНСЫ (ERP)
  Future<Map<String, dynamic>> getFinances() async {
    final response = await http.get(
      Uri.parse('$baseUrl/erp/finances'), 
      headers: await _getHeaders(requiresAuth: true)
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body); // Возвращает { "total_revenue": ..., "transactions": [...] }
    }
    throw Exception('Ошибка загрузки финансов');
  }

  // Регистрация сотрудника админом
  Future<bool> registerEmployee({
    required String login,
    required String email,
    required String password,
    required String role,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register/employee'),
      headers: await _getHeaders(requiresAuth: true),
      body: jsonEncode({
        'login': login,
        'email': email,
        'password': password,
        'role': role,
      }),
    );
    return response.statusCode == 201;
  }

  // Выход (Очистка локальных данных)
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('user_role');
  }
}