import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'customer_statement_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _searchController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('العملاء'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showAddCustomerDialog(context),
                        icon: const Icon(Icons.add),
                        label: const Text('إضافة عميل / محل جديد'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('customers').snapshots(),
                  builder: (context, snapshot) {
                    final docs = snapshot.data?.docs ?? [];
                    final customerCount = docs.length;
                    double totalDebt = 0;
                    for (var doc in docs) {
                      final data = doc.data() as Map<String, dynamic>;
                      totalDebt += (data['totalDebt'] ?? 0).toDouble();
                    }

                    return StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance.collection('payments').snapshots(),
                      builder: (context, paySnapshot) {
                        double collectedToday = 0;
                        final now = DateTime.now();
                        for (var doc in paySnapshot.data?.docs ?? []) {
                          final data = doc.data() as Map<String, dynamic>;
                          final ts = data['createdAt'] as Timestamp?;
                          if (ts == null) continue;
                          final date = ts.toDate();
                          if (date.year == now.year && date.month == now.month && date.day == now.day) {
                            collectedToday += (data['amount'] ?? 0).toDouble();
                          }
                        }

                        return Row(
                          children: [
                            Expanded(child: _statCard('عدد العملاء', '$customerCount', Colors.blue)),
                            const SizedBox(width: 8),
                            Expanded(child: _statCard('محصل اليوم', '${collectedToday.toStringAsFixed(0)} ج.م', Colors.green)),
                            const SizedBox(width: 8),
                            Expanded(child: _statCard('إجمالي الديون', '${totalDebt.toStringAsFixed(0)} ج.م', Colors.orange)),
                          ],
                        );
                      },
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'ابحث بالاسم أو الهاتف...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('customers').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final query = _searchController.text.trim();
                final docs = snapshot.data!.docs.where((d) {
                  final data = d.data() as Map<String, dynamic>;
                  final name = (data['name'] ?? '').toString();
                  final phone = (data['phone'] ?? '').toString();
                  return query.isEmpty || name.contains(query) || phone.contains(query);
                }).toList();

                if (docs.isEmpty) {
                  return const Center(
                    child: Text('لسه مفيش عملاء\nدوس على "إضافة عميل" فوق',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final docId = docs[index].id;
                    final debt = (data['totalDebt'] ?? 0).toDouble();
                    final lastPayment = data['lastPaymentAt'] as Timestamp?;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(data['name'] ?? '',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: debt > 0 ? Colors.orange.shade50 : Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: debt > 0 ? Colors.orange : Colors.green),
                                  ),
                                  child: Text(
                                    debt > 0 ? '${debt.toStringAsFixed(0)} ج.م' : 'خالص الحساب',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: debt > 0 ? Colors.orange.shade800 : Colors.green.shade800,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if ((data['phone'] ?? '').toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.phone, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(data['phone'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                  ],
                                ),
                              ),
                            if ((data['address'] ?? '').toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Row(
                                  children: [
                                    const Icon(Icons.location_on, size: 14, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(data['address'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                    ),
                                  ],
                                ),
                              ),
                            if (lastPayment != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_today, size: 13, color: Colors.grey),
                                    const SizedBox(width: 4),
                                    Text(
                                      'آخر سداد: ${lastPayment.toDate().year}-${lastPayment.toDate().month.toString().padLeft(2, '0')}-${lastPayment.toDate().day.toString().padLeft(2, '0')}',
                                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 10),
                            if (debt > 0)
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => _showPaymentDialog(context, docId, data['name'] ?? '', debt),
                                  icon: const Icon(Icons.payments, size: 16, color: Colors.teal),
                                  label: const Text('تسجيل سداد دفعة', style: TextStyle(color: Colors.teal)),
                                  style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.teal)),
                                ),
                              ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: TextButton.icon(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => CustomerStatementScreen(
                                            customerId: docId,
                                            customerName: data['name'] ?? '',
                                          ),
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.receipt_long, size: 16, color: Colors.teal),
                                    label: const Text('كشف الحساب', style: TextStyle(color: Colors.teal, fontSize: 12)),
                                  ),
                                ),
                                Expanded(
                                  child: TextButton.icon(
                                    onPressed: () => _showEditDialog(context, docId, data),
                                    icon: const Icon(Icons.edit, size: 16, color: Colors.blue),
                                    label: const Text('تعديل', style: TextStyle(color: Colors.blue, fontSize: 12)),
                                  ),
                                ),
                                Expanded(
                                  child: TextButton.icon(
                                    onPressed: () => _showDeleteDialog(context, docId, data['name'] ?? ''),
                                    icon: const Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                    label: const Text('حذف', style: TextStyle(color: Colors.red, fontSize: 12)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }

  void _showAddCustomerDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة عميل جديد'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'اسم العميل / المحل'),
              ),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'رقم التليفون'),
                keyboardType: TextInputType.phone,
              ),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'العنوان (اختياري)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              FirebaseFirestore.instance.collection('customers').add({
                'name': name,
                'phone': phoneController.text.trim(),
                'address': addressController.text.trim(),
                'totalDebt': 0,
                'createdAt': FieldValue.serverTimestamp(),
              });
              Navigator.pop(context);
            },
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(BuildContext context, String docId, Map<String, dynamic> data) {
    final nameController = TextEditingController(text: data['name'] ?? '');
    final phoneController = TextEditingController(text: data['phone'] ?? '');
    final addressController = TextEditingController(text: data['address'] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تعديل بيانات العميل'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'اسم العميل / المحل'),
              ),
              TextField(
                controller: phoneController,
                decoration: const InputDecoration(labelText: 'رقم التليفون'),
                keyboardType: TextInputType.phone,
              ),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(labelText: 'العنوان (اختياري)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              FirebaseFirestore.instance.collection('customers').doc(docId).update({
                'name': name,
                'phone': phoneController.text.trim(),
                'address': addressController.text.trim(),
              });
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, String docId, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف العميل'),
        content: Text('متأكد عايز تحذف "$name"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('customers').doc(docId).delete();
              Navigator.pop(context);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showPaymentDialog(BuildContext context, String customerId, String name, double currentDebt) {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تسجيل سداد دفعة - $name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('الدين الحالي: ${currentDebt.toStringAsFixed(0)} ج.م', style: const TextStyle(color: Colors.orange)),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'المبلغ المدفوع', suffixText: 'ج.م'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text.trim()) ?? 0;
              if (amount <= 0) return;

              final batch = FirebaseFirestore.instance.batch();
              final customerRef = FirebaseFirestore.instance.collection('customers').doc(customerId);
              batch.update(customerRef, {
                'totalDebt': FieldValue.increment(-amount),
                'lastPaymentAt': FieldValue.serverTimestamp(),
              });
              final paymentRef = FirebaseFirestore.instance.collection('payments').doc();
              batch.set(paymentRef, {
                'customerId': customerId,
                'customerName': name,
                'amount': amount,
                'createdAt': FieldValue.serverTimestamp(),
              });
              await batch.commit();

              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('تسجيل السداد'),
          ),
        ],
      ),
    );
  }
}