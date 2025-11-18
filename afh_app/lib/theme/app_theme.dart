import 'package:flutter/material.dart';

class AppTheme {
  // Green theme colors - Private constants
  static const Color _primaryGreen = Color(0xFF2E7D32);
  static const Color _lightGreen = Color(0xFFE8F5E8);
  static const Color _mediumGreen = Color(0xFF4CAF50);
  static const Color _darkGreen = Color(0xFF1B5E20);
  static const Color _accentGreen = Color(0xFF66BB6A);

  // Public getters for colors
  static Color get primaryGreen => _primaryGreen;
  static Color get lightGreen => _lightGreen;
  static Color get mediumGreen => _mediumGreen;
  static Color get darkGreen => _darkGreen;
  static Color get accentGreen => _accentGreen;

  // Light Theme
  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: _primaryGreen,
      primaryColorLight: _lightGreen,
      primaryColorDark: _darkGreen,
      colorScheme: const ColorScheme.light(
        primary: _primaryGreen,
        secondary: _accentGreen,
        background: _lightGreen,
      ),
      scaffoldBackgroundColor: _lightGreen,
      appBarTheme: const AppBarTheme(
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryGreen,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: _darkGreen,
          fontWeight: FontWeight.bold,
        ),
        bodyLarge: TextStyle(
          color: _darkGreen,
        ),
      ),
    );
  }

  // Dark Theme (optional - based on your requirements)
  static ThemeData get darkTheme {
    return ThemeData(
      primaryColor: _darkGreen,
      colorScheme: const ColorScheme.dark(
        primary: _mediumGreen,
        secondary: _accentGreen,
        background: _darkGreen,
      ),
      scaffoldBackgroundColor: _darkGreen,
    );
  }
}