import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإعدادات'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Text(
          'صفحة الإعدادات هنبنيها بالتفصيل بعد كده',
          style: TextStyle(color: Colors.grey),
        ),
      ),
    );
  }
}