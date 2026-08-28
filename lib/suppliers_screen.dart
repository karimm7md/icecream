import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'supplier_statement_screen.dart';

class SuppliersScreen extends StatelessWidget {
  const SuppliersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الموردين والشركات'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('suppliers').orderBy('name').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('لسه مفيش موردين مسجلين\nدوس + عشان تضيف أول مورد',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final docId = docs[index].id;
              final debt = (data['totalDebt'] ?? 0).toDouble();

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFF0891B2),
                            child: Icon(Icons.local_shipping, color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(data['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w500)),
                                Text(data['phone'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: debt > 0 ? Colors.red.shade50 : Colors.green.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: debt > 0 ? Colors.red : Colors.green),
                            ),
                            child: Text(
                              debt > 0 ? 'عليك ${debt.toStringAsFixed(0)} ج.م' : 'خالص الحساب',
                              style: TextStyle(fontSize: 11, color: debt > 0 ? Colors.red.shade800 : Colors.green.shade800),
                            ),
                          ),
                        ],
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
                                    builder: (_) => SupplierStatementScreen(
                                      supplierId: docId,
                                      supplierName: data['name'] ?? '',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.receipt_long, size: 16, color: Colors.indigo),
                              label: const Text('كشف الحساب', style: TextStyle(color: Colors.indigo, fontSize: 12)),
                            ),
                          ),
                          if (debt > 0)
                            IconButton(
                              icon: const Icon(Icons.payments, color: Colors.teal, size: 20),
                              onPressed: () => _showPaymentDialog(context, docId, data['name'] ?? '', debt),
                            ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                            onPressed: () => _showEditDialog(context, docId, data),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                            onPressed: () => _showDeleteDialog(context, docId, data['name'] ?? ''),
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0891B2),
        onPressed: () => _showAddDialog(context),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة مورد جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'اسم المورد / الشركة')),
            TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'رقم التليفون'), keyboardType: TextInputType.phone),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              FirebaseFirestore.instance.collection('suppliers').add({
                'name': name,
                'phone': phoneController.text.trim(),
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

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تعديل بيانات المورد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'اسم المورد / الشركة')),
            TextField(controller: phoneController, decoration: const InputDecoration(labelText: 'رقم التليفون'), keyboardType: TextInputType.phone),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              FirebaseFirestore.instance.collection('suppliers').doc(docId).update({
                'name': name,
                'phone': phoneController.text.trim(),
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
        title: const Text('حذف المورد'),
        content: Text('متأكد عايز تحذف "$name"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('suppliers').doc(docId).delete();
              Navigator.pop(context);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showPaymentDialog(BuildContext context, String supplierId, String name, double currentDebt) {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('تسديد دفعة - $name'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('المديونية الحالية: ${currentDebt.toStringAsFixed(0)} ج.م', style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'المبلغ المدفوع للمورد', suffixText: 'ج.م'),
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
              final supplierRef = FirebaseFirestore.instance.collection('suppliers').doc(supplierId);
              batch.update(supplierRef, {'totalDebt': FieldValue.increment(-amount)});
              final paymentRef = FirebaseFirestore.instance.collection('supplier_payments').doc();
              batch.set(paymentRef, {
                'supplierId': supplierId,
                'supplierName': name,
                'amount': amount,
                'createdAt': FieldValue.serverTimestamp(),
              });
              await batch.commit();

              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('تسديد'),
          ),
        ],
      ),
    );
  }
}