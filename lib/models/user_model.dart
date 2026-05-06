// user_model.dart
class User {
  final int id;
  final String username;
  final String? displayName;
  final bool isActive;

  User({
    required this.id,
    required this.username,
    this.displayName,
    required this.isActive,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'],
      displayName: json['display_name'],
      isActive: json['is_active'] ?? true,
    );
  }
}

class LoginRequest {
  final String username;
  final String password;

  LoginRequest({required this.username, required this.password});

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'password': password,
    };
  }
}

class RegisterRequest {
  final String username;
  final String password;
  final String? displayName;

  RegisterRequest({
    required this.username,
    required this.password,
    this.displayName,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'username': username,
      'password': password,
    };
    
    if (displayName != null) {
      data['display_name'] = displayName;
    }
    
    return data;
  }
}

class AuthResponse {
  final String accessToken;
  final String tokenType;
  final int userId;
  final String username;
  final String? displayName;
  final String? refreshToken; // Добавлен refresh token
  final String? role;

  AuthResponse({
    required this.accessToken,
    required this.tokenType,
    required this.userId,
    required this.username,
    this.displayName,
    this.refreshToken,
    this.role,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      accessToken: json['access_token'],
      tokenType: json['token_type'] ?? 'bearer',
      userId: json['user_id'] ?? json['userId'] ?? 0,
      username: json['username'],
      displayName: json['display_name'],
      refreshToken: json['refresh_token'],
      role: json['role'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access_token': accessToken,
      'token_type': tokenType,
      'user_id': userId,
      'username': username,
      'display_name': displayName,
      'refresh_token': refreshToken,
    };
  }
}