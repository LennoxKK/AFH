import 'package:flutter/material.dart';
import 'screens/disease_screen.dart';

void main() {
  runApp(const AFHApp());
}

class AFHApp extends StatelessWidget {
  const AFHApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'African First Health',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: Colors.grey.shade50,
      ),
      home: const DiseasesScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}