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
  String? _role;  // ← ДОБАВЛЕНО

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
  String? get role => _role;  // ← ДОБАВЛЕНО

  // ===== ПРОВЕРКА СТАТУСА АВТОРИЗАЦИИ =====
  Future<void> checkAuthStatus() async {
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
        _role = _sharedPreferences.getRole();  // ← ДОБАВЛЕНО: загружаем роль
        
        if (kDebugMode) {
          print('✅ Пользователь $_username авторизован (ID: $_userId, роль: $_role)');
        }
      } else {
        _isAuthenticated = false;
        _userId = null;
        _username = null;
        _displayName = null;
        _role = null;  // ← ДОБАВЛЕНО
        
        if (kDebugMode) {
          print('⚠️ Пользователь не авторизован');
        }
      }
    } catch (e) {
      _isAuthenticated = false;
      _role = null;  // ← ДОБАВЛЕНО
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
      _role = authResponse.role;  // ← ДОБАВЛЕНО
      
      // Сохраняем роль в SharedPreferences через authService
      // authService.login уже сохраняет все данные
      
      notifyListeners();
      
      print('✅ Успешный вход: $_username, роль: $_role');
      print('🔍 Роль в SharedPreferences: ${_sharedPreferences.getRole()}');
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // ===== РЕГИСТРАЦИЯ =====
  Future<void> register(String username, String password, {String? displayName, String role = 'student'}) async {
    _setLoading(true);
    _error = null;

    try {
      final authResponse = await _authService.register(username, password, displayName: displayName, role: role);
      
      _isAuthenticated = true;
      _userId = authResponse.userId;
      _username = authResponse.username;
      _displayName = authResponse.displayName;
      _role = authResponse.role;  // ← ДОБАВЛЕНО
      
      notifyListeners();
      
      print('✅ Успешная регистрация: $_username, роль: $_role');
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
      _role = null;  // ← ДОБАВЛЕНО
      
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
    print('role: $_role');  // ← ДОБАВЛЕНО
    print('isLoading: $_isLoading');
    print('error: $_error');
  }
}