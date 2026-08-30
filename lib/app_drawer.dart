import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'settings_screen.dart';
import 'suppliers_screen.dart';
import 'expenses_screen.dart';
import 'reps_screen.dart';
import 'my_inventory_screen.dart';
import 'user_role.dart';
import 'credit_list_screen.dart';
import 'freezers_screen.dart';
import 'categories_screen.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? '';
    final isAdmin = isCurrentUserAdmin();

    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: const Color(0xFF0891B2),
            padding: const EdgeInsets.only(top: 50, bottom: 20, right: 16, left: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.icecream, color: Color(0xFF0891B2), size: 30),
                ),
                const SizedBox(height: 10),
                Text(userEmail, style: const TextStyle(color: Colors.white, fontSize: 14), overflow: TextOverflow.ellipsis),
                if (isAdmin)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('مدير', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            leading: const Icon(Icons.warehouse, color: Color(0xFF0891B2)),
            title: const Text('مخزوني'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MyInventoryScreen()));
            },
          ),
          ListTile(
  leading: const Icon(Icons.credit_score, color: Color(0xFF0891B2)),
  title: const Text('كشف المديونيات'),
  onTap: () {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const CreditListScreen()));
  },
),
ListTile(
  leading: const Icon(Icons.kitchen, color: Color(0xFF0891B2)),
  title: const Text('تلاجاتي'),
  onTap: () {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const FreezersScreen()));
  },
),
          if (isAdmin) ...[
            ListTile(
              leading: const Icon(Icons.local_shipping, color: Color(0xFF0891B2)),
              title: const Text('الموردين والشركات'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SuppliersScreen()));
              },
            ),
            ListTile(
  leading: const Icon(Icons.category, color: Color(0xFF0891B2)),
  title: const Text('التصنيفات'),
  onTap: () {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen()));
  },
),
            ListTile(
              leading: const Icon(Icons.receipt_long, color: Color(0xFF0891B2)),
              title: const Text('المصروفات'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.badge, color: Color(0xFF0891B2)),
              title: const Text('المناديب والسيارة'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const RepsScreen()));
              },
            ),
          ],
          ListTile(
            leading: const Icon(Icons.settings, color: Color(0xFF0891B2)),
            title: const Text('الإعدادات'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('تسجيل الخروج', style: TextStyle(color: Colors.red)),
            onTap: () => FirebaseAuth.instance.signOut(),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}