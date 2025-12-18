// providers/auth_provider.dart
import 'package:flutter/foundation.dart';
import '../../../services/auth_service.dart';
import '../../../services/shared_preferences_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService;
  final SharedPreferencesService _sharedPreferences;
  
  bool _isLoading = false;
  String? _error;
  bool _isAuthenticated = false;
  int? _userId;
  String? _username;
  String? _displayName;

  AuthProvider({
    required AuthService authService,
    required SharedPreferencesService sharedPreferences,
  }) : _authService = authService,
       _sharedPreferences = sharedPreferences {
    // Проверяем статус авторизации при создании
    checkAuthStatus();
  }

  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _isAuthenticated;
  int? get userId => _userId;
  String? get username => _username;
  String? get displayName => _displayName;

  // ===== ПРОВЕРКА СТАТУСА АВТОРИЗАЦИИ =====
  Future<void> checkAuthStatus() async { // Убрали нижнее подчеркивание в начале
  _setLoading(true);
  _error = null;
  
  try {
    // Проверяем через SharedPreferencesService
    final isLoggedIn = await _sharedPreferences.isLoggedIn();
    
    if (isLoggedIn) {
      _isAuthenticated = true;
      _userId = _sharedPreferences.getUserId();
      _username = _sharedPreferences.getUsername();
      _displayName = _sharedPreferences.getDisplayName();
      
      if (kDebugMode) {
        print('✅ Пользователь $_username авторизован (ID: $_userId)');
      }
    } else {
      _isAuthenticated = false;
      _userId = null;
      _username = null;
      _displayName = null;
      
      if (kDebugMode) {
        print('⚠️ Пользователь не авторизован');
      }
    }
  } catch (e) {
    _isAuthenticated = false;
    _error = 'Ошибка проверки статуса авторизации: $e';
    
    if (kDebugMode) {
      print('❌ Ошибка при проверке статуса авторизации: $e');
    }
  } finally {
    _setLoading(false);
    notifyListeners();
  }
}

  // ===== ВХОД =====
  Future<void> login(String username, String password) async {
    _setLoading(true);
    _error = null;

    try {
      final authResponse = await _authService.login(username, password);
      
      _isAuthenticated = true;
      _userId = authResponse.userId;
      _username = authResponse.username;
      _displayName = authResponse.displayName;
      
      notifyListeners();
      
      print('✅ Успешный вход: $_username (ID: $_userId)');
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ===== РЕГИСТРАЦИЯ =====
  Future<void> register(String username, String password, {String? displayName}) async {
    _setLoading(true);
    _error = null;

    try {
      final authResponse = await _authService.register(username, password, displayName: displayName);
      
      _isAuthenticated = true;
      _userId = authResponse.userId;
      _username = authResponse.username;
      _displayName = authResponse.displayName;
      
      notifyListeners();
      
      print('✅ Успешная регистрация: $_username (ID: $_userId)');
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ===== ВЫХОД =====
  Future<void> logout() async {
    _setLoading(true);
    
    try {
      await _authService.logout();
      
      _isAuthenticated = false;
      _userId = null;
      _username = null;
      _displayName = null;
      
      notifyListeners();
      
      print('✅ Успешный выход из системы');
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ===== ОБНОВЛЕНИЕ ДАННЫХ ПОЛЬЗОВАТЕЛЯ =====
  // УДАЛЕН метод updateProfile, так как его нет в AuthService
  
  // ===== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ =====
  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  // ===== ДЕБАГ ИНФОРМАЦИЯ =====
  Future<void> printDebugInfo() async {
    print('=== DEBUG AUTH PROVIDER ===');
    print('isAuthenticated: $_isAuthenticated');
    print('userId: $_userId');
    print('username: $_username');
    print('displayName: $_displayName');
    print('isLoading: $_isLoading');
    print('error: $_error');
  }
}