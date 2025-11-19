// lib/models/user_model.dart - FOLLOWS DISEASE_MODEL PATTERN

class AuthResponse {
  final bool success;
  final dynamic data;
  final String? status;
  final String? message;
  final String? token;

  AuthResponse({
    required this.success,
    required this.data,
    this.status,
    this.message,
    this.token,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      success: json['success'] ?? (json['status'] == 'success'),
      data: json['data'],
      status: json['status'],
      message: json['message'],
      token: json['token'],
    );
  }

  // Helper method to get as UserData
  UserData? get asUser {
    if (data is Map<String, dynamic>) {
      try {
        return UserData.fromJson(data as Map<String, dynamic>);
      } catch (e) {
        return null;
      }
    }
    return null;
  }
}

class UserData {
  final int userId;
  final String email;
  final String firstName;
  final String lastName;
  final String? phone;
  final bool isActive;
  final String? createdAt;
  final String? updatedAt;

  UserData({
    required this.userId,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.phone,
    required this.isActive,
    this.createdAt,
    this.updatedAt,
  });

  String get fullName => '$firstName $lastName';

  factory UserData.fromJson(Map<String, dynamic> json) {
    return UserData(
      userId: json['user_id'] ?? 0,
      email: json['email'] ?? '',
      firstName: json['first_name'] ?? '',
      lastName: json['last_name'] ?? '',
      phone: json['phone'],
      isActive: json['is_active'] ?? false,
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'email': email,
      'first_name': firstName,
      'last_name': lastName,
      'phone': phone,
      'is_active': isActive,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}