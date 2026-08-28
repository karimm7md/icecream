import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfitsScreen extends StatelessWidget {
  const ProfitsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('invoices')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final weekStart = today.subtract(const Duration(days: 6));

          double todayRevenue = 0, todayCost = 0, todayQty = 0;
          double weekRevenue = 0, weekCost = 0, weekQty = 0;

          final Map<String, double> weeklyProfitByDay = {};
          for (int i = 0; i < 7; i++) {
            final d = weekStart.add(Duration(days: i));
            weeklyProfitByDay['${d.month}/${d.day}'] = 0;
          }

          final Map<String, double> productProfitWeek = {};
          final Map<String, double> productQtyWeek = {};

          for (var doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final ts = data['createdAt'] as Timestamp?;
            if (ts == null) continue;
            final date = ts.toDate();
            final dayOnly = DateTime(date.year, date.month, date.day);
            final items = (data['items'] as List?) ?? [];

            double invoiceRevenue = 0, invoiceCost = 0, invoiceQty = 0;
            for (var item in items) {
              final price = (item['price'] ?? 0).toDouble();
              final buyPrice = (item['buyPrice'] ?? 0).toDouble();
              final qty = (item['quantity'] ?? 0) as num;
              final name = item['name'] ?? '';
              final revenue = price * qty;
              final cost = buyPrice * qty;
              final profit = revenue - cost;

              invoiceRevenue += revenue;
              invoiceCost += cost;
              invoiceQty += qty;

              if (!dayOnly.isBefore(weekStart)) {
                productProfitWeek[name] = (productProfitWeek[name] ?? 0) + profit;
                productQtyWeek[name] = (productQtyWeek[name] ?? 0) + qty;
              }
            }

            if (dayOnly == today) {
              todayRevenue += invoiceRevenue;
              todayCost += invoiceCost;
              todayQty += invoiceQty;
            }

            if (!dayOnly.isBefore(weekStart)) {
              weekRevenue += invoiceRevenue;
              weekCost += invoiceCost;
              weekQty += invoiceQty;
              final key = '${dayOnly.month}/${dayOnly.day}';
              weeklyProfitByDay[key] = (weeklyProfitByDay[key] ?? 0) + (invoiceRevenue - invoiceCost);
            }
          }

          final todayProfit = todayRevenue - todayCost;
          final weekProfit = weekRevenue - weekCost;

          final topProfitProducts = productProfitWeek.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final topQtyProducts = productQtyWeek.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          final maxDailyProfit = weeklyProfitByDay.values.isEmpty
              ? 1.0
              : weeklyProfitByDay.values.reduce((a, b) => a > b ? a : b).clamp(1, double.infinity);

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              const Text('أرباح اليوم', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _statCard('المبيعات', '${todayRevenue.toStringAsFixed(0)} ج.م', Colors.blue)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCard('التكلفة', '${todayCost.toStringAsFixed(0)} ج.م', Colors.grey)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _statCard('صافي الربح', '${todayProfit.toStringAsFixed(0)} ج.م', Colors.green)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCard('كمية مباعة', '${todayQty.toStringAsFixed(0)} كرتونة', Colors.orange)),
                ],
              ),

              const SizedBox(height: 20),
              const Text('آخر 7 أيام', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _statCard('المبيعات', '${weekRevenue.toStringAsFixed(0)} ج.م', Colors.blue)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCard('التكلفة', '${weekCost.toStringAsFixed(0)} ج.م', Colors.grey)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _statCard('صافي الربح', '${weekProfit.toStringAsFixed(0)} ج.م', Colors.green)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCard('كمية مباعة', '${weekQty.toStringAsFixed(0)} كرتونة', Colors.orange)),
                ],
              ),

              const SizedBox(height: 20),
              const Text('الربح اليومي (آخر 7 أيام)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: weeklyProfitByDay.entries.map((entry) {
                      final ratio = maxDailyProfit > 0 ? (entry.value / maxDailyProfit).clamp(0.0, 1.0) : 0.0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            SizedBox(width: 40, child: Text(entry.key, style: const TextStyle(fontSize: 11, color: Colors.grey))),
                            Expanded(
                              child: Stack(
                                children: [
                                  Container(
                                    height: 16,
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  FractionallySizedBox(
                                    widthFactor: ratio,
                                    child: Container(
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF0891B2),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 60,
                              child: Text(
                                '${entry.value.toStringAsFixed(0)} ج.م',
                                textAlign: TextAlign.left,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              const SizedBox(height: 20),
              const Text('أعلى الأصناف ربحًا (آخر 7 أيام)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (topProfitProducts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('مفيش بيانات لسه', style: TextStyle(color: Colors.grey)),
                )
              else
                ...topProfitProducts.take(5).toList().asMap().entries.map((e) {
                  final rank = e.key + 1;
                  final entry = e.value;
                  return _rankRow(rank, entry.key, '+${entry.value.toStringAsFixed(0)} ج.م', Colors.green);
                }),

              const SizedBox(height: 20),
              const Text('أعلى الأصناف مبيعًا (كمية آخر 7 أيام)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (topQtyProducts.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('مفيش بيانات لسه', style: TextStyle(color: Colors.grey)),
                )
              else
                ...topQtyProducts.take(5).toList().asMap().entries.map((e) {
                  final rank = e.key + 1;
                  final entry = e.value;
                  return _rankRow(rank, entry.key, '${entry.value.toStringAsFixed(0)} كرتونة', Colors.blue);
                }),

              const SizedBox(height: 20),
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
            Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _rankRow(int rank, String name, String value, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 14,
          backgroundColor: const Color(0xFF0891B2),
          child: Text('$rank', style: const TextStyle(color: Colors.white, fontSize: 12)),
        ),
        title: Text(name, style: const TextStyle(fontSize: 13)),
        trailing: Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
      ),
    );
  }
}