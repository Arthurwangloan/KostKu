import 'package:flutter/material.dart';
import 'features/auth/login_screen.dart';

void main() {
  runApp(const KostManageApp());
}

class KostManageApp extends StatelessWidget {
  const KostManageApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KostManage',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2563EB),
        ),
        scaffoldBackgroundColor: const Color(0xFFF3F6FC),
        fontFamily: 'Roboto',
      ),
      home: const LoginScreen(),
    );
  }
}