// lib/services/shared_preferences_service.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesService {
  // ===== КЛЮЧИ ДЛЯ ХРАНЕНИЯ =====
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _usernameKey = 'username';
  static const String _displayNameKey = 'display_name';
  static const String _roleKey = 'user_role';           // ← ДОБАВЛЕНО
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _tokenExpiryKey = 'token_expiry';
  static const String _lastLoginKey = 'last_login';
  static const String _appThemeKey = 'app_theme';
  static const String _languageKey = 'app_language';
  static const String _notificationsEnabledKey = 'notifications_enabled';
  static const String _biometricEnabledKey = 'biometric_enabled';

  // ===== СИНГЛТОН ПАТТЕРН =====
  static SharedPreferencesService? _instance;
  static SharedPreferences? _prefs;

  SharedPreferencesService._();

  factory SharedPreferencesService() {
    return _instance ??= SharedPreferencesService._();
  }

  static Future<SharedPreferencesService> getInstance() async {
    if (_instance == null) {
      _instance = SharedPreferencesService._();
      await _instance!._init();
    }
    return _instance!;
  }

  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  void _checkInitialization() {
    if (_prefs == null) {
      throw Exception('SharedPreferencesService не инициализирован. Вызовите getInstance()');
    }
  }

  // ===== МЕТОДЫ ДЛЯ РАБОТЫ С ТОКЕНАМИ =====
  Future<void> saveAccessToken(String token) async {
    _checkInitialization();
    await _prefs!.setString(_accessTokenKey, token);
    await _setTokenExpiry(token);
  }

  String? getAccessToken() {
    _checkInitialization();
    return _prefs!.getString(_accessTokenKey);
  }

  Future<void> saveRefreshToken(String token) async {
    _checkInitialization();
    await _prefs!.setString(_refreshTokenKey, token);
  }

  String? getRefreshToken() {
    _checkInitialization();
    return _prefs!.getString(_refreshTokenKey);
  }

  Future<void> removeTokens() async {
    _checkInitialization();
    await _prefs!.remove(_accessTokenKey);
    await _prefs!.remove(_refreshTokenKey);
    await _prefs!.remove(_tokenExpiryKey);
  }

  // ===== МЕТОДЫ ДЛЯ РАБОТЫ С ДАННЫМИ ПОЛЬЗОВАТЕЛЯ =====
  Future<void> saveUserData({
    required int userId,
    required String username,
    String? displayName,
    String? role,            // ← ДОБАВЛЕНО
    String? accessToken,
    String? refreshToken,
  }) async {
    _checkInitialization();
    
    await _prefs!.setInt(_userIdKey, userId);
    await _prefs!.setString(_usernameKey, username);
    
    if (displayName != null) {
      await _prefs!.setString(_displayNameKey, displayName);
    }
    
    if (role != null) {      // ← ДОБАВЛЕНО
      await _prefs!.setString(_roleKey, role);
    }
    
    if (accessToken != null) {
      await saveAccessToken(accessToken);
    }
    
    if (refreshToken != null) {
      await saveRefreshToken(refreshToken);
    }
    
    await setLoggedIn(true);
    await _setLastLogin();
  }

  int? getUserId() {
    _checkInitialization();
    return _prefs!.getInt(_userIdKey);
  }

  String? getUsername() {
    _checkInitialization();
    return _prefs!.getString(_usernameKey);
  }

  String? getDisplayName() {
    _checkInitialization();
    return _prefs!.getString(_displayNameKey);
  }

  // ← ДОБАВЛЕНО
  String? getRole() {
    _checkInitialization();
    return _prefs!.getString(_roleKey);
  }

  Future<void> updateDisplayName(String displayName) async {
    _checkInitialization();
    await _prefs!.setString(_displayNameKey, displayName);
  }

  // ===== МЕТОДЫ ДЛЯ ПРОВЕРКИ АУТЕНТИФИКАЦИИ =====
  Future<bool> isLoggedIn() async {
    _checkInitialization();
    
    try {
      final isLoggedIn = _prefs!.getBool(_isLoggedInKey) ?? false;
      final token = getAccessToken();
      
      // Если нет токена или флага - точно не залогинен
      if (!isLoggedIn || token == null) {
        return false;
      }
      
      // Проверяем валидность токена, но НЕ СБРАСЫВАЕМ isLoggedIn если проверка упала
      try {
        return await isTokenValid();
      } catch (e) {
        print('⚠️ Ошибка проверки токена, но считаем что залогинены: $e');
        // Если проверка упала - всё равно считаем что залогинены
        // Токен будет обновлён при следующем запросе к API
        return true; // ← ВАЖНО: возвращаем true при ошибке проверки!
      }
    } catch (e) {
      print('Ошибка проверки статуса входа: $e');
      return false;
    }
  }

  Future<void> setLoggedIn(bool value) async {
    _checkInitialization();
    await _prefs!.setBool(_isLoggedInKey, value);
    
    if (value) {
      await _setLastLogin();
    } else {
      await _prefs!.remove(_lastLoginKey);
    }
  }

  // ===== МЕТОДЫ ДЛЯ РАБОТЫ С JWT ТОКЕНАМИ =====
  Future<bool> isTokenValid() async {
    final token = getAccessToken();
    if (token == null) return false;

    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        return false;
      }

      final payload = _decodeJwtPayload(parts[1]);
      if (payload == null) return false;

      if (payload.containsKey('exp')) {
        final expiry = DateTime.fromMillisecondsSinceEpoch(payload['exp'] * 1000);
        final now = DateTime.now();
        final buffer = const Duration(minutes: 5);
        final expiryWithBuffer = expiry.subtract(buffer);
        return now.isBefore(expiryWithBuffer);
      }

      return true;
    } catch (e) {
      print('Ошибка проверки токена: $e');
      return false;
    }
  }

  DateTime? getTokenExpiry() {
    _checkInitialization();
    final expiryString = _prefs!.getString(_tokenExpiryKey);
    if (expiryString != null) {
      return DateTime.parse(expiryString);
    }
    return null;
  }

  Future<void> _setTokenExpiry(String token) async {
    try {
      final parts = token.split('.');
      if (parts.length == 3) {
        final payload = _decodeJwtPayload(parts[1]);
        if (payload != null && payload.containsKey('exp')) {
          final expiry = DateTime.fromMillisecondsSinceEpoch(payload['exp'] * 1000);
          await _prefs!.setString(_tokenExpiryKey, expiry.toIso8601String());
        }
      }
    } catch (e) {
      print('Ошибка установки времени истечения токена: $e');
    }
  }

  Map<String, dynamic>? _decodeJwtPayload(String payload) {
    try {
      String normalizedPayload = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalizedPayload));
      return json.decode(decoded);
    } catch (e) {
      print('Ошибка декодирования JWT payload: $e');
      return null;
    }
  }

  // ===== МЕТОДЫ ДЛЯ УПРАВЛЕНИЯ СЕССИЕЙ =====
  Future<void> clearAllUserData() async {
    _checkInitialization();
    
    await _prefs!.remove(_accessTokenKey);
    await _prefs!.remove(_refreshTokenKey);
    await _prefs!.remove(_userIdKey);
    await _prefs!.remove(_usernameKey);
    await _prefs!.remove(_displayNameKey);
    await _prefs!.remove(_roleKey);       // ← ДОБАВЛЕНО
    await _prefs!.remove(_isLoggedInKey);
    await _prefs!.remove(_tokenExpiryKey);
    await _prefs!.remove(_lastLoginKey);
  }

  DateTime? getLastLogin() {
    _checkInitialization();
    final lastLoginString = _prefs!.getString(_lastLoginKey);
    if (lastLoginString != null) {
      return DateTime.parse(lastLoginString);
    }
    return null;
  }

  Future<void> _setLastLogin() async {
    _checkInitialization();
    await _prefs!.setString(_lastLoginKey, DateTime.now().toIso8601String());
  }

  // ===== МЕТОДЫ ДЛЯ НАСТРОЕК ПРИЛОЖЕНИЯ =====
  Future<void> saveTheme(String theme) async {
    _checkInitialization();
    await _prefs!.setString(_appThemeKey, theme);
  }

  String getTheme() {
    _checkInitialization();
    return _prefs!.getString(_appThemeKey) ?? 'light';
  }

  Future<void> saveLanguage(String language) async {
    _checkInitialization();
    await _prefs!.setString(_languageKey, language);
  }

  String getLanguage() {
    _checkInitialization();
    return _prefs!.getString(_languageKey) ?? 'ru';
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    _checkInitialization();
    await _prefs!.setBool(_notificationsEnabledKey, enabled);
  }

  bool getNotificationsEnabled() {
    _checkInitialization();
    return _prefs!.getBool(_notificationsEnabledKey) ?? true;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _checkInitialization();
    await _prefs!.setBool(_biometricEnabledKey, enabled);
  }

  bool getBiometricEnabled() {
    _checkInitialization();
    return _prefs!.getBool(_biometricEnabledKey) ?? false;
  }

  // ===== ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ =====
  Map<String, dynamic> getAllUserData() {
    _checkInitialization();
    return {
      'user_id': getUserId(),
      'username': getUsername(),
      'display_name': getDisplayName(),
      'role': getRole(),                // ← ДОБАВЛЕНО
      'access_token': getAccessToken(),
      'refresh_token': getRefreshToken(),
      'is_logged_in': _prefs!.getBool(_isLoggedInKey) ?? false,
      'token_expiry': getTokenExpiry()?.toIso8601String(),
      'last_login': getLastLogin()?.toIso8601String(),
      'app_theme': getTheme(),
      'app_language': getLanguage(),
      'notifications_enabled': getNotificationsEnabled(),
      'biometric_enabled': getBiometricEnabled(),
    };
  }

  Future<void> printAllData() async {
    final data = getAllUserData();
    print('=== SHARED PREFERENCES DATA ===');
    data.forEach((key, value) {
      print('  $key: $value');
    });
    print('===============================');
  }

  Future<bool> isFirstLaunch() async {
    _checkInitialization();
    final firstLaunchKey = 'first_launch';
    final isFirstLaunch = _prefs!.getBool(firstLaunchKey) ?? true;
    
    if (isFirstLaunch) {
      await _prefs!.setBool(firstLaunchKey, false);
    }
    
    return isFirstLaunch;
  }

  Future<void> clearAllData() async {
    _checkInitialization();
    await _prefs!.clear();
  }

  bool containsKey(String key) {
    _checkInitialization();
    return _prefs!.containsKey(key);
  }

  Set<String> getAllKeys() {
    _checkInitialization();
    return _prefs!.getKeys();
  }

  Future<void> remove(String key) async {
    _checkInitialization();
    await _prefs!.remove(key);
  }

  Future<void> saveEncrypted(String key, String value) async {
    _checkInitialization();
    final encodedValue = base64.encode(utf8.encode(value));
    await _prefs!.setString('enc_$key', encodedValue);
  }

  String? getEncrypted(String key) {
    _checkInitialization();
    final encodedValue = _prefs!.getString('enc_$key');
    if (encodedValue != null) {
      try {
        return utf8.decode(base64.decode(encodedValue));
      } catch (e) {
        return null;
      }
    }
    return null;
  }
}