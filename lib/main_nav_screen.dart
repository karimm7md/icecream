import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'products_screen.dart';
import 'invoices_screen.dart';
import 'customers_screen.dart';
import 'profits_screen.dart';
import 'app_drawer.dart';
import 'user_role.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = isCurrentUserAdmin();

    final screens = <Widget>[
      const HomeScreen(),
      const ProductsScreen(),
      const InvoicesScreen(),
      const CustomersScreen(),
      if (isAdmin) const ProfitsScreen(),
    ];

    final navItems = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
      const BottomNavigationBarItem(icon: Icon(Icons.icecream), label: 'المنتجات'),
      const BottomNavigationBarItem(icon: Icon(Icons.receipt_long), label: 'الفواتير'),
      const BottomNavigationBarItem(icon: Icon(Icons.people), label: 'العملاء'),
      if (isAdmin) const BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'الأرباح'),
    ];

    if (_currentIndex >= screens.length) {
      _currentIndex = 0;
    }

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('برنامج الآيسكريم'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF0891B2),
        unselectedItemColor: Colors.grey,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: navItems,
      ),
    );
  }
}