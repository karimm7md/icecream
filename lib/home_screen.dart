import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'products_screen.dart';
import 'receive_shipment_screen.dart';
import 'customers_screen.dart';
import 'calculator_screen.dart';
import 'expenses_screen.dart';
import 'my_inventory_screen.dart';
import 'user_role.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userEmail = FirebaseAuth.instance.currentUser?.email ?? '';
    final userName = userEmail.split('@').first;
    final isAdmin = isCurrentUserAdmin();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return Container(
      color: const Color(0xFFF5F7FA),
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('invoices').snapshots(),
        builder: (context, invoiceSnap) {
          double todayRevenue = 0, todayCost = 0;
          if (invoiceSnap.hasData) {
            for (var doc in invoiceSnap.data!.docs) {
              final data = doc.data() as Map<String, dynamic>;
              final ts = data['createdAt'] as Timestamp?;
              if (ts == null) continue;
              final d = ts.toDate();
              if (d.year == today.year && d.month == today.month && d.day == today.day) {
                final items = (data['items'] as List?) ?? [];
                for (var item in items) {
                  final price = (item['price'] ?? 0).toDouble();
                  final buyPrice = (item['buyPrice'] ?? 0).toDouble();
                  final qty = (item['quantity'] ?? 0) as num;
                  todayRevenue += price * qty;
                  todayCost += buyPrice * qty;
                }
              }
            }
          }
          final todayGrossProfit = todayRevenue - todayCost;

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('expenses').snapshots(),
            builder: (context, expenseSnap) {
              double todayExpenses = 0;
              if (expenseSnap.hasData) {
                for (var doc in expenseSnap.data!.docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final ts = data['createdAt'] as Timestamp?;
                  if (ts == null) continue;
                  final d = ts.toDate();
                  if (d.year == today.year && d.month == today.month && d.day == today.day) {
                    todayExpenses += (data['amount'] ?? 0).toDouble();
                  }
                }
              }
              final finalNetProfit = todayGrossProfit - todayExpenses;

              return StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('meta').doc('dailyGoal').snapshots(),
                builder: (context, goalSnap) {
                  final goalData = goalSnap.data?.data() as Map<String, dynamic>?;
                  final goal = (goalData?['amount'] ?? 0).toDouble();
                  final progress = goal > 0 ? (todayRevenue / goal).clamp(0.0, 1.0) : 0.0;

                  return ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      Card(
                        color: const Color(0xFF0891B2),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('أهلاً بيك يا $userName 🍦',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                              const SizedBox(height: 10),
                              InkWell(
                                onTap: () => _showSetGoalDialog(context, goal),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          goal > 0
                                              ? 'الهدف اليومي: ${todayRevenue.toStringAsFixed(0)} / ${goal.toStringAsFixed(0)} ج.م'
                                              : 'دوس هنا عشان تحدد هدف مبيعات يومي',
                                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                                        ),
                                        const Icon(Icons.edit, color: Colors.white70, size: 14),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 8,
                                        backgroundColor: Colors.white24,
                                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 2.2,
                        children: [
                          _quickAction(context,
                              icon: Icons.icecream,
                              label: 'المنتجات والأصناف',
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductsScreen()))),
                          _quickAction(context,
                              icon: Icons.local_shipping,
                              label: 'استلام شحنة',
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReceiveShipmentScreen()))),
                          _quickAction(context,
                              icon: Icons.people,
                              label: 'العملاء والديون',
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomersScreen()))),
                          _quickAction(context,
                              icon: Icons.calculate,
                              label: 'حاسبة سريعة',
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalculatorScreen()))),
                          if (isAdmin)
  _quickAction(context,
      icon: Icons.receipt_long,
      label: 'المصروفات',
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpensesScreen()))),
                              _quickAction(context,
                              icon: Icons.warehouse,
                              label: 'مخزوني',
                              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MyInventoryScreen()))),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text('ملخص اليوم', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: _statCard(icon: Icons.trending_up, label: 'المبيعات', value: '${todayRevenue.toStringAsFixed(0)} ج.م', color: Colors.blue)),
                          const SizedBox(width: 10),
                          Expanded(child: _statCard(icon: Icons.shopping_cart, label: 'تكلفة الشراء', value: '${todayCost.toStringAsFixed(0)} ج.م', color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _statCard(icon: Icons.savings, label: 'ربح البضاعة (قبل المصاريف)', value: '${todayGrossProfit.toStringAsFixed(0)} ج.م', color: Colors.teal)),
                          const SizedBox(width: 10),
                          Expanded(child: _statCard(icon: Icons.local_gas_station, label: 'مصروفات اليوم', value: '${todayExpenses.toStringAsFixed(0)} ج.م', color: Colors.red)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _statCard(
                        icon: Icons.account_balance_wallet,
                        label: 'صافي الربح النهائي (في جيبك)',
                        value: '${finalNetProfit.toStringAsFixed(0)} ج.م',
                        color: finalNetProfit >= 0 ? Colors.green : Colors.red,
                        big: true,
                      ),
                      const SizedBox(height: 16),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('products').snapshots(),
                        builder: (context, snapshot) {
                          int totalItems = 0;
                          double totalStockValue = 0;
                          if (snapshot.hasData) {
                            for (var doc in snapshot.data!.docs) {
                              final data = doc.data() as Map<String, dynamic>;
                              final qty = (data['quantity'] ?? 0) as num;
                              final buyPrice = (data['buyPrice'] ?? 0).toDouble();
                              totalItems++;
                              totalStockValue += qty * buyPrice;
                            }
                          }
                          return Row(
                            children: [
                              Expanded(child: _statCard(icon: Icons.inventory_2, label: 'عدد الأصناف', value: '$totalItems', color: Colors.blue)),
                              const SizedBox(width: 10),
                              Expanded(child: _statCard(icon: Icons.warehouse, label: 'قيمة المخزون', value: '${totalStockValue.toStringAsFixed(0)} ج.م', color: Colors.indigo)),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('products').where('quantity', isLessThanOrEqualTo: 2).snapshots(),
                        builder: (context, snapshot) {
                          final count = snapshot.data?.docs.length ?? 0;
                          if (count == 0) return const SizedBox.shrink();
                          return Card(
                            color: Colors.red.shade50,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  const Icon(Icons.warning_amber, color: Colors.red),
                                  const SizedBox(width: 8),
                                  Expanded(child: Text('فيه $count صنف كميته قربت تخلص في المخزون', style: const TextStyle(color: Colors.red))),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  void _showSetGoalDialog(BuildContext context, double currentGoal) {
    final controller = TextEditingController(text: currentGoal > 0 ? currentGoal.toStringAsFixed(0) : '');
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تحديد الهدف اليومي'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'هدف المبيعات اليومي', suffixText: 'ج.م'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              final amount = double.tryParse(controller.text.trim()) ?? 0;
              FirebaseFirestore.instance.collection('meta').doc('dailyGoal').set({'amount': amount});
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Widget _quickAction(BuildContext context, {required IconData icon, required String label, required VoidCallback onTap}) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: Colors.grey.shade300)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF0891B2), size: 22),
              const SizedBox(width: 8),
              Expanded(child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard({required IconData icon, required String label, required String value, required Color color, bool big = false}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: big ? 22 : 17, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}