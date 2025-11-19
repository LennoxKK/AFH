// lib/services/auth_service.dart - FOLLOWS DISEASE_SERVICE PATTERN

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../config/api_config.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  // MOCK AUTH ENDPOINTS - Replace with real endpoints when available
  static String get login => "${API.BASE_URL}/auth/login";
  static String get register => "${API.BASE_URL}/auth/register";
  static String get logout => "${API.BASE_URL}/auth/logout";

  Future<AuthResponse?> loginUser(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse(login),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['success'] == true || data['status'] == 'success') {
          final authResponse = AuthResponse.fromJson(data);

          // Save token and user data
          if (authResponse.token != null) {
            await _saveToken(authResponse.token!);
          }
          if (authResponse.asUser != null) {
            await _saveUser(authResponse.asUser!);
          }

          return authResponse;
        } else {
          throw Exception('Login failed: ${data['message']}');
        }
      } else {
        print('Login failed: ${response.statusCode} - ${response.body}');
        throw Exception('Server responded with status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error during login: $e');
      print('🔄 Using mock authentication...');
      return _mockLogin(email, password);
    }
  }

  Future<AuthResponse?> registerUser({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? phone,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(register),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'ngrok-skip-browser-warning': 'true',
        },
        body: json.encode({
          'email': email,
          'password': password,
          'first_name': firstName,
          'last_name': lastName,
          'phone': phone,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> data = json.decode(response.body);

        if (data['success'] == true || data['status'] == 'success') {
          return AuthResponse.fromJson(data);
        } else {
          throw Exception('Registration failed: ${data['message']}');
        }
      } else {
        print('Registration failed: ${response.statusCode} - ${response.body}');
        throw Exception('Server responded with status: ${response.statusCode}');
      }
    } catch (e) {
      print('Error during registration: $e');
      print('🔄 Using mock registration...');
      return _mockRegister(email, password, firstName, lastName, phone);
    }
  }

  Future<void> logoutUser() async {
    try {
      // Call logout endpoint if available
      final token = await getToken();
      if (token != null) {
        await http.post(
          Uri.parse(logout),
          headers: {
            'Authorization': 'Bearer $token',
            'ngrok-skip-browser-warning': 'true',
          },
        );
      }
    } catch (e) {
      print('Error during logout API call: $e');
    } finally {
      // Always clear local storage
      await _clearAuthData();
    }
  }

  // MOCK AUTHENTICATION - Same pattern as DiseaseService fallback
  AuthResponse _mockLogin(String email, String password) {
    // Simple validation for demo
    if (email.isEmpty || password.isEmpty) {
      return AuthResponse(
        success: false,
        data: null,
        message: 'Email and password are required',
        status: 'error',
      );
    }

    if (password.length < 6) {
      return AuthResponse(
        success: false,
        data: null,
        message: 'Password must be at least 6 characters',
        status: 'error',
      );
    }

    // Mock successful login
    final userData = {
      'user_id': 1,
      'email': email,
      'first_name': 'Demo',
      'last_name': 'User',
      'phone': '+1234567890',
      'is_active': true,
      'created_at': '2024-01-01',
      'updated_at': '2024-01-01',
    };

    return AuthResponse(
      success: true,
      data: userData,
      status: 'success',
      message: 'Login successful (mock)',
      token: 'mock_jwt_token_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  AuthResponse _mockRegister(
    String email,
    String password,
    String firstName,
    String lastName,
    String? phone,
  ) {
    if (email.isEmpty ||
        password.isEmpty ||
        firstName.isEmpty ||
        lastName.isEmpty) {
      return AuthResponse(
        success: false,
        data: null,
        message: 'All fields are required',
        status: 'error',
      );
    }

    if (password.length < 6) {
      return AuthResponse(
        success: false,
        data: null,
        message: 'Password must be at least 6 characters',
        status: 'error',
      );
    }

    // Mock successful registration
    final userData = {
      'user_id': DateTime.now().millisecondsSinceEpoch,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      'is_active': true,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    return AuthResponse(
      success: true,
      data: userData,
      status: 'success',
      message: 'Registration successful (mock)',
    );
  }

  // TOKEN MANAGEMENT
  Future<void> _saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> _saveUser(UserData user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, json.encode(user.toJson()));
  }

  Future<UserData?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);
    if (userJson != null) {
      try {
        final userMap = json.decode(userJson) as Map<String, dynamic>;
        return UserData.fromJson(userMap);
      } catch (e) {
        print('Error parsing user data: $e');
      }
    }
    return null;
  }

  Future<void> _clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // Helper method to check if using mock data
  bool isUsingMockAuth(AuthResponse response) {
    return response.message?.contains('mock') ?? false;
  }
}
