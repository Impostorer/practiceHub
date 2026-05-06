import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/subject_model.dart';
import '../models/practice_model.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';
import 'shared_preferences_service.dart';
import 'dart:typed_data';

class ApiService {
  static const String baseUrl = 'http://localhost:8000';
  final http.Client client;
  final SharedPreferencesService sharedPreferences;

  // Флаг для предотвращения одновременного обновления токена
  bool _isRefreshingToken = false;
  final List<Completer<void>> _refreshTokenCompleters = [];

  ApiService({
    http.Client? client,
    required this.sharedPreferences,
  }) : client = client ?? http.Client();

  // ===== БАЗОВЫЕ МЕТОДЫ =====

  // ИСПРАВЛЕНО: Метод публичный, а не приватный
  Future<Map<String, String>> getHeaders({bool includeAuth = true}) async {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (includeAuth) {
      final token = sharedPreferences.getAccessToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  Future<http.Response> _handleResponse(http.Response response) async {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response;
    } else if (response.statusCode == 401) {
      // Попытка обновить токен при 401 ошибке
      final refreshed = await _refreshTokenIfNeeded();
      if (!refreshed) {
        throw ApiException(
          statusCode: response.statusCode,
          message: 'Сессия истекла. Пожалуйста, войдите снова.',
          isUnauthorized: true,
        );
      }
      // После обновления токена повторяем запрос
      throw ApiException(
        statusCode: response.statusCode,
        message: 'Требуется повторный запрос после обновления токена',
        shouldRetry: true,
      );
    } else if (response.statusCode == 403) {
      throw ApiException(
        statusCode: response.statusCode,
        message: 'Доступ запрещен',
        isUnauthorized: true,
      );
    } else {
      try {
        final errorData = json.decode(response.body);
        throw ApiException(
          statusCode: response.statusCode,
          message: errorData['detail'] ?? response.body,
        );
      } catch (e) {
        throw ApiException(
          statusCode: response.statusCode,
          message: response.body,
        );
      }
    }
  }

  Future<bool> _refreshTokenIfNeeded() async {
    if (_isRefreshingToken) {
      final completer = Completer<void>();
      _refreshTokenCompleters.add(completer);
      await completer.future;
      return true;
    }

    _isRefreshingToken = true;
    try {
      final refreshToken = sharedPreferences.getRefreshToken();
      if (refreshToken == null) return false;

      final response = await client.post(
        Uri.parse('$baseUrl/auth/refresh'),
        headers: {'Authorization': 'Bearer $refreshToken'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final newAccessToken = data['access_token'];
        final newRefreshToken = data['refresh_token'];

        await sharedPreferences.saveAccessToken(newAccessToken);
        if (newRefreshToken != null) {
          await sharedPreferences.saveRefreshToken(newRefreshToken);
        }
        return true;
      }
      return false;
    } catch (e) {
      print('Ошибка обновления токена: $e');
      return false;
    } finally {
      _isRefreshingToken = false;
      for (final completer in _refreshTokenCompleters) {
        completer.complete();
      }
      _refreshTokenCompleters.clear();
    }
  }

  Future<T> _makeRequest<T>(
    Future<http.Response> Function() request, {
    bool retryOnUnauthorized = true,
  }) async {
    try {
      final response = await request();
      final handledResponse = await _handleResponse(response);

      if (T.toString() == 'void' || T.toString() == 'Null') {
        return null as T;
      }

      return _parseResponse<T>(handledResponse);
    } on ApiException catch (e) {
      if (e.shouldRetry && retryOnUnauthorized) {
        final response = await request();
        final handledResponse = await _handleResponse(response);

        if (T.toString() == 'void' || T.toString() == 'Null') {
          return null as T;
        }

        return _parseResponse<T>(handledResponse);
      }
      rethrow;
    } catch (e) {
      throw ApiException(
        statusCode: 0,
        message: 'Network error: $e',
      );
    }
  }

  T _parseResponse<T>(http.Response response) {
    final data = json.decode(response.body);

    if (T.toString() == 'void' || T.toString() == 'Null') {
      return null as T;
    }

    if (T == AuthResponse) {
      return AuthResponse.fromJson(data) as T;
    } else if (T == List<Subject>) {
      return (data as List).map((item) => Subject.fromJson(item)).toList() as T;
    } else if (T == Subject) {
      return Subject.fromJson(data) as T;
    } else if (T == List<Practice>) {
      return (data as List).map((item) => Practice.fromJson(item)).toList() as T;
    } else if (T == Practice) {
      return Practice.fromJson(data) as T;
    } else if (T == List<Task>) {
      return (data as List).map((item) => Task.fromJson(item)).toList() as T;
    } else if (T == Task) {
      return Task.fromJson(data) as T;
    } else if (T == String) {
      return data as T;
    } else if (T == bool) {
      return (response.statusCode == 200) as T;
    } else if (T == Map<String, dynamic>) {
      return data as T;
    } else if (T == List<Map<String, dynamic>>) {
      return (data as List).map((item) => Map<String, dynamic>.from(item)).toList() as T;
    } else {
      throw Exception('Unsupported type: $T');
    }
  }

  // ===== ПРЕДМЕТЫ =====

  Future<List<Subject>> getSubjects() async {
    return await _makeRequest<List<Subject>>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/subjects'),
        headers: headers,
      );
    });
  }

  Future<Subject> getSubject(int id) async {
    return await _makeRequest<Subject>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/subjects/$id'),
        headers: headers,
      );
    });
  }

  Future<Subject> createSubject(CreateSubject subject) async {
    return await _makeRequest<Subject>(() async {
      final headers = await getHeaders();
      return await client.post(
        Uri.parse('$baseUrl/subjects'),
        headers: headers,
        body: json.encode(subject.toJson()),
      );
    });
  }

  Future<Subject> updateSubject(int id, String title) async {
    return await _makeRequest<Subject>(() async {
      final headers = await getHeaders();
      return await client.put(
        Uri.parse('$baseUrl/subjects/$id'),
        headers: headers,
        body: json.encode({'title': title}),
      );
    });
  }

  Future<void> deleteSubject(int id) async {
    await _makeRequest<void>(() async {
      final headers = await getHeaders();
      return await client.delete(
        Uri.parse('$baseUrl/subjects/$id'),
        headers: headers,
      );
    });
  }

  // ===== ПРАКТИЧЕСКИЕ РАБОТЫ =====

  Future<List<Practice>> getPractices() async {
    return await _makeRequest<List<Practice>>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/practices'),
        headers: headers,
      );
    });
  }

  Future<List<Practice>> getPracticesBySubject(int subjectId) async {
    return await _makeRequest<List<Practice>>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/practices/subject/$subjectId'),
        headers: headers,
      );
    });
  }

  Future<Practice> getPractice(int id) async {
    return await _makeRequest<Practice>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/practices/$id'),
        headers: headers,
      );
    });
  }

  Future<Practice> createPractice(CreatePractice practice) async {
    return await _makeRequest<Practice>(() async {
      final headers = await getHeaders();
      return await client.post(
        Uri.parse('$baseUrl/practices'),
        headers: headers,
        body: json.encode(practice.toJson()),
      );
    });
  }

  Future<Practice> updatePracticeCondition(int practiceId, String condition) async {
    return await _makeRequest<Practice>(() async {
      final headers = await getHeaders();
      return await client.patch(
        Uri.parse('$baseUrl/practices/$practiceId/condition'),
        headers: headers,
        body: json.encode({'condition': condition}),
      );
    });
  }

  Future<void> deletePractice(int id) async {
    await _makeRequest<void>(() async {
      final headers = await getHeaders();
      return await client.delete(
        Uri.parse('$baseUrl/practices/$id'),
        headers: headers,
      );
    });
  }

  Future<Practice> completePractice(int practiceId) async {
    return await _makeRequest<Practice>(() async {
      final headers = await getHeaders();
      return await client.patch(
        Uri.parse('$baseUrl/practices/$practiceId/complete'),
        headers: headers,
      );
    });
  }

  // ===== ЗАДАЧИ =====

  Future<List<Task>> getTasksByPractice(int practiceId) async {
    return await _makeRequest<List<Task>>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/tasks/practice/$practiceId'),
        headers: headers,
      );
    });
  }

  Future<Task> createTask(CreateTask task) async {
    return await _makeRequest<Task>(() async {
      final headers = await getHeaders();
      return await client.post(
        Uri.parse('$baseUrl/tasks'),
        headers: headers,
        body: json.encode(task.toJson()),
      );
    });
  }

  Future<void> deleteTask(int id) async {
    await _makeRequest<void>(() async {
      final headers = await getHeaders();
      return await client.delete(
        Uri.parse('$baseUrl/tasks/$id'),
        headers: headers,
      );
    });
  }

  // ===== ФАЙЛЫ =====

  Future<String> uploadFile(Uint8List fileBytes, String fileName) async {
    try {
      print('🔄 Загрузка файла: $fileName (${fileBytes.length} bytes)');

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/upload-file-bytes/'),
      );

      final token = sharedPreferences.getAccessToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      String contentType = 'application/octet-stream';
      final lowerFileName = fileName.toLowerCase();
      if (lowerFileName.endsWith('.pdf')) {
        contentType = 'application/pdf';
      } else if (lowerFileName.endsWith('.doc')) {
        contentType = 'application/msword';
      } else if (lowerFileName.endsWith('.docx')) {
        contentType = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      } else if (lowerFileName.endsWith('.xls')) {
        contentType = 'application/vnd.ms-excel';
      } else if (lowerFileName.endsWith('.xlsx')) {
        contentType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      } else if (lowerFileName.endsWith('.txt')) {
        contentType = 'text/plain';
      }

      request.files.add(http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
        contentType: MediaType.parse(contentType),
      ));

      request.fields['filename'] = fileName;

      final response = await client.send(request);
      final responseBody = await http.Response.fromStream(response);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(responseBody.body);
        final fileUrl = data['url'];
        print('✅ Файл загружен: $fileUrl');
        return fileUrl;
      } else {
        throw ApiException(
          statusCode: response.statusCode,
          message: 'HTTP ${response.statusCode}: ${responseBody.body}',
        );
      }
    } catch (e) {
      print('❌ Ошибка загрузки файла: $e');
      throw ApiException(
        statusCode: 0,
        message: 'File upload failed: $e',
      );
    }
  }

  Future<Task> createTaskWithFile(CreateTask task, Uint8List fileBytes, String fileName) async {
    try {
      final fileUrl = await uploadFile(fileBytes, fileName);

      final taskWithFile = CreateTask(
        idPractice: task.idPractice,
        description: task.description,
        file: fileUrl,
      );

      return await createTask(taskWithFile);
    } catch (e) {
      print('❌ Ошибка создания задачи с файлом: $e');

      final taskWithoutFile = CreateTask(
        idPractice: task.idPractice,
        description: task.description,
        file: 'Нет файла',
      );

      return await createTask(taskWithoutFile);
    }
  }

  // ===== ПОДПИСКИ СТУДЕНТА =====

  Future<void> subscribeToSubject(int subjectId) async {
    await _makeRequest<void>(() async {
      final headers = await getHeaders();
      return await client.post(
        Uri.parse('$baseUrl/subjects/$subjectId/subscribe'),
        headers: headers,
      );
    });
  }

  Future<void> unsubscribeFromSubject(int subjectId) async {
    await _makeRequest<void>(() async {
      final headers = await getHeaders();
      return await client.delete(
        Uri.parse('$baseUrl/subjects/$subjectId/unsubscribe'),
        headers: headers,
      );
    });
  }

  Future<List<Subject>> getStudentSubjects() async {
    return await _makeRequest<List<Subject>>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/student/subjects'),
        headers: headers,
      );
    });
  }

  Future<List<Subject>> getTeacherSubjects() async {
    return await _makeRequest<List<Subject>>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/teacher/subjects'),
        headers: headers,
      );
    });
  }

  // ===== ОТПРАВКА ЗАДАНИЙ =====

  Future<List<Map<String, dynamic>>> getStudentSubmissions() async {
    return await _makeRequest<List<Map<String, dynamic>>>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/student/submissions'),
        headers: headers,
      );
    });
  }

  Future<List<Map<String, dynamic>>> getPendingSubmissions() async {
    return await _makeRequest<List<Map<String, dynamic>>>(() async {
      final headers = await getHeaders();
      return await client.get(
        Uri.parse('$baseUrl/teacher/pending-submissions'),
        headers: headers,
      );
    });
  }

  Future<void> submitTask(int taskId, {String? fileUrl, String? textAnswer}) async {
    await _makeRequest<void>(() async {
      final headers = await getHeaders();
      return await client.post(
        Uri.parse('$baseUrl/tasks/$taskId/submit'),
        headers: headers,
        body: json.encode({
          'task_id': taskId,
          'file_url': fileUrl,
          'text_answer': textAnswer,
        }),
      );
    });
  }

  Future<void> checkSubmission(int submissionId, String score, {String? comment}) async {
    await _makeRequest<void>(() async {
      final headers = await getHeaders();
      return await client.post(
        Uri.parse('$baseUrl/submissions/$submissionId/check'),
        headers: headers,
        body: json.encode({
          'score': score,
          'comment': comment,
        }),
      );
    });
  }

  // ===== HEALTH CHECK =====

  Future<bool> healthCheck() async {
    try {
      final response = await client
          .get(
            Uri.parse('$baseUrl/health'),
          )
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } on TimeoutException {
      return false;
    } catch (e) {
      return false;
    }
  }

  // ===== УТИЛИТЫ =====

  Future<void> clearAuthData() async {
    await sharedPreferences.clearAllUserData();
  }

  Future<String?> getCurrentToken() async {
    return sharedPreferences.getAccessToken();
  }

  Future<bool> isTokenValid() async {
    return await sharedPreferences.isTokenValid();
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  final bool isUnauthorized;
  final bool shouldRetry;

  ApiException({
    required this.statusCode,
    required this.message,
    this.isUnauthorized = false,
    this.shouldRetry = false,
  });

  @override
  String toString() {
    if (isUnauthorized) {
      return 'Авторизация не удалась. Пожалуйста, войдите снова.';
    }
    return message;
  }
}