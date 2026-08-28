import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MyInventoryScreen extends StatelessWidget {
  const MyInventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مخزوني'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('products').orderBy('name').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs.toList();

          if (docs.isEmpty) {
            return const Center(
              child: Text('لسه مفيش أصناف في الدليل', style: TextStyle(color: Colors.grey)),
            );
          }

          docs.sort((a, b) {
            final qa = ((a.data() as Map<String, dynamic>)['quantity'] ?? 0) as num;
            final qb = ((b.data() as Map<String, dynamic>)['quantity'] ?? 0) as num;
            return qa.compareTo(qb);
          });

          int totalQty = 0;
          double totalValue = 0;
          int lowStockCount = 0;
          int outOfStockCount = 0;

          for (var doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            final qty = ((data['quantity'] ?? 0) as num).toInt();
            final buyPrice = (data['buyPrice'] ?? 0).toDouble();
            totalQty += qty;
            totalValue += qty * buyPrice;
            if (qty == 0) outOfStockCount++;
            else if (qty <= 2) lowStockCount++;
          }

          final lowStockItems = docs.where((doc) {
            final qty = (((doc.data() as Map<String, dynamic>)['quantity'] ?? 0) as num).toInt();
            return qty <= 2;
          }).toList();

          final normalItems = docs.where((doc) {
            final qty = (((doc.data() as Map<String, dynamic>)['quantity'] ?? 0) as num).toInt();
            return qty > 2;
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Row(
                children: [
                  Expanded(child: _statCard('إجمالي القطع', '$totalQty', Colors.blue)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCard('قيمة المخزون', '${totalValue.toStringAsFixed(0)} ج.م', Colors.teal)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _statCard('قرب يخلص', '$lowStockCount', Colors.orange)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCard('خلص خالص', '$outOfStockCount', Colors.red)),
                ],
              ),
              if (lowStockItems.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  children: const [
                    Icon(Icons.warning_amber, color: Colors.red, size: 18),
                    SizedBox(width: 6),
                    Text('محتاج تجيب منه في أقرب فرصة', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.red)),
                  ],
                ),
                const SizedBox(height: 8),
                ...lowStockItems.map((doc) => _productRow(doc, urgent: true)),
              ],
              const SizedBox(height: 20),
              const Text('باقي الأصناف', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (normalItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('كل الأصناف قربت تخلص!', style: TextStyle(color: Colors.grey)),
                )
              else
                ...normalItems.map((doc) => _productRow(doc, urgent: false)),
            ],
          );
        },
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _productRow(QueryDocumentSnapshot doc, {required bool urgent}) {
    final data = doc.data() as Map<String, dynamic>;
    final name = data['name'] ?? '';
    final qty = ((data['quantity'] ?? 0) as num).toInt();
    final categoryIcon = data['categoryIcon'] ?? '🍦';
    final unit = data['unit'] ?? 'قطعة';

    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      color: urgent ? Colors.red.shade50 : null,
      child: ListTile(
        leading: Text(categoryIcon, style: const TextStyle(fontSize: 22)),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text(unit, style: const TextStyle(fontSize: 11)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$qty',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: qty == 0 ? Colors.red : (qty <= 2 ? Colors.orange : Colors.teal),
              ),
            ),
            Text(qty == 0 ? 'خلص' : 'متاح', style: TextStyle(fontSize: 10, color: qty == 0 ? Colors.red : Colors.grey)),
          ],
        ),
      ),
    );
  }
}