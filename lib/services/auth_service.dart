// auth_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/user_model.dart';
import 'shared_preferences_service.dart';

class AuthService {
  static const String baseUrl = 'http://localhost:8000';
  final SharedPreferencesService sharedPreferences;
  final http.Client client;

  AuthService({
    required this.sharedPreferences,
    http.Client? client,
  }) : client = client ?? http.Client();

  // ===== ВХОД =====
  Future<AuthResponse> login(String username, String password) async {
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final authResponse = AuthResponse.fromJson(data);

        print('🔍 ДАННЫЕ ОТ API: $data'); // ← ДОБАВИТЬ
        
        // Сохраняем ВСЕ данные пользователя включая роль
        await sharedPreferences.saveUserData(
          userId: authResponse.userId,
          username: authResponse.username,
          displayName: authResponse.displayName,
          role: data['role'],  // ← ВАЖНО: сохраняем роль
          accessToken: authResponse.accessToken,
          refreshToken: authResponse.refreshToken,
        );

        print('🔍 СРАЗУ ПОСЛЕ СОХРАНЕНИЯ:');  // ← ДОБАВИТЬ
        print('🔍 Роль из SharedPreferences: ${sharedPreferences.getRole()}'); // ← ДОБАВИТЬ
        
        return authResponse;
      } else {
        throw Exception('Ошибка входа: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Ошибка сети: $e');
    }
  }

  // ===== РЕГИСТРАЦИЯ =====
  Future<AuthResponse> register(String username, String password,
      {String? displayName, String role = 'student'}) async {
    try {
      final response = await client.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'username': username,
          'password': password,
          'display_name': displayName,
          'role': role, // ← Уже строка 'student' или 'teacher'
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        final authResponse = AuthResponse.fromJson(data);

        // Сохраняем данные пользователя
        await sharedPreferences.saveUserData(
          userId: authResponse.userId,
          username: authResponse.username,
          displayName: authResponse.displayName,
          role: data['role'],
          accessToken: authResponse.accessToken,
          refreshToken: authResponse.refreshToken,
        );

        return authResponse;
      } else {
        // ДОБАВИТЬ детали ошибки
        final errorData = json.decode(response.body);
        throw Exception(
            'Ошибка регистрации: ${errorData['detail'] ?? response.body}');
      }
    } catch (e) {
      throw Exception('Ошибка сети: $e');
    }
  }

  // ===== ВЫХОД =====
  Future<void> logout() async {
    try {
      final token = sharedPreferences.getAccessToken();
      if (token != null) {
        await client.post(
          Uri.parse('$baseUrl/auth/logout'),
          headers: {'Authorization': 'Bearer $token'},
        );
      }
    } catch (e) {
      print('Ошибка при выходе: $e');
    } finally {
      // Всегда очищаем локальные данные
      await sharedPreferences.clearAllUserData();
    }
  }

  // ===== ПРОВЕРКА СТАТУСА АВТОРИЗАЦИИ =====
  Future<bool> isLoggedIn() async {
    return await sharedPreferences.isLoggedIn();
  }

  // ===== ПОЛУЧЕНИЕ ДАННЫХ ПОЛЬЗОВАТЕЛЯ =====
  Future<int?> getUserId() async {
    return sharedPreferences.getUserId();
  }

  Future<String?> getUsername() async {
    return sharedPreferences.getUsername();
  }

  Future<String?> getDisplayName() async {
    return sharedPreferences.getDisplayName();
  }

  // ===== ОБНОВЛЕНИЕ ПРОФИЛЯ =====
  Future<User> updateProfile(String newDisplayName) async {
    try {
      final token = sharedPreferences.getAccessToken();
      if (token == null) {
        throw Exception('Токен не найден');
      }

      final response = await client.put(
        Uri.parse('$baseUrl/auth/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({'display_name': newDisplayName}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final user = User.fromJson(data);

        // Обновляем отображаемое имя
        await sharedPreferences.updateDisplayName(newDisplayName);

        return user;
      } else {
        throw Exception('Ошибка обновления профиля: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Ошибка сети: $e');
    }
  }

  // ===== ОБНОВЛЕНИЕ ТОКЕНА =====
  Future<bool> refreshToken() async {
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
    }
  }

  // ===== ПРОВЕРКА ВАЛИДНОСТИ ТОКЕНА =====
  Future<bool> checkTokenValidity() async {
    return await sharedPreferences.isTokenValid();
  }

  // ===== УТИЛИТЫ =====
  Future<void> printDebugInfo() async {
    await sharedPreferences.printAllData();
  }
}
