// lib/main.dart - UPDATED WITH AUTH ROUTING

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/disease_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Check if user is logged in
  final authService = AuthService();
  final isLoggedIn = await authService.isLoggedIn();

  runApp(AFHApp(isLoggedIn: isLoggedIn));
}

class AFHApp extends StatelessWidget {
  final bool isLoggedIn;

  const AFHApp({super.key, required this.isLoggedIn});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'African First Health',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey.shade50,
      ),
      home: isLoggedIn ? DiseasesScreen() : LoginScreen(),
      debugShowCheckedModeBanner: false,
      routes: {
        '/login': (context) => LoginScreen(),
        '/diseases': (context) => DiseasesScreen(),
      },
    );
  }
}
