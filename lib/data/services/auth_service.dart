import 'dart:convert';
import 'api_service.dart';

/// Authentication service for user registration and login
class AuthService {
  final ApiService _apiService = ApiService();
  
  /// Register a new user
  Future<Map<String, dynamic>> register(String email, String password) async {
    try {
      final response = await _apiService.post(
        '/api/auth/register',
        {
          'email': email,
          'password': password,
        },
        requiresAuth: false,
      );
      
      return jsonDecode(response.body);
    } catch (e) {
      throw AuthException('Registration failed: $e');
    }
  }
  
  /// Login with email and password
  Future<bool> login(String email, String password) async {
    try {
      final response = await _apiService.post(
        '/api/auth/login',
        {
          'email': email,
          'password': password,
        },
        requiresAuth: false,
      );
      
      final data = jsonDecode(response.body);
      await _apiService.saveTokens(
        data['access_token'],
        data['refresh_token'],
      );
      
      return true;
    } catch (e) {
      throw AuthException('Login failed: $e');
    }
  }
  
  /// Logout the current user
  Future<void> logout() async {
    await _apiService.clearTokens();
  }
  
  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final token = await _apiService.getAccessToken();
    return token != null;
  }
  
  /// Get current user information
  Future<Map<String, dynamic>> getCurrentUser() async {
    try {
      final response = await _apiService.get('/api/auth/me');
      return jsonDecode(response.body);
    } catch (e) {
      throw AuthException('Failed to get user info: $e');
    }
  }
  
  /// Refresh the access token
  Future<bool> refreshToken() async {
    return await _apiService.refreshAccessToken();
  }
}

/// Exception for authentication errors
class AuthException implements Exception {
  final String message;
  AuthException(this.message);
  
  @override
  String toString() => message;
}
