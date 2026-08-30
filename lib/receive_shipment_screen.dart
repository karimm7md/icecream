import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReceiveShipmentScreen extends StatefulWidget {
  const ReceiveShipmentScreen({super.key});

  @override
  State<ReceiveShipmentScreen> createState() => _ReceiveShipmentScreenState();
}

class _ReceiveShipmentScreenState extends State<ReceiveShipmentScreen> {
  final Map<String, TextEditingController> _controllers = {};
  final _paidController = TextEditingController(text: '0');
  String? _selectedSupplierId;
  String? _selectedSupplierName;
  String? _selectedCategory;
  bool _isSaving = false;

  TextEditingController _controllerFor(String productId) {
    return _controllers.putIfAbsent(productId, () => TextEditingController());
  }

  @override
  void dispose() {
    for (var c in _controllers.values) {
      c.dispose();
    }
    _paidController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('استلام شحنة من المورد'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('suppliers').orderBy('name').snapshots(),
        builder: (context, supplierSnap) {
          final supplierDocs = supplierSnap.data?.docs ?? [];

          if (supplierSnap.hasData && supplierDocs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'لسه مفيش موردين مسجلين\nروح صفحة "الموردين والشركات" من القائمة الجانبية وضيف مورد الأول',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            );
          }

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('products').orderBy('name').snapshots(),
            builder: (context, productSnap) {
              if (!productSnap.hasData) return const Center(child: CircularProgressIndicator());
              final allProductDocs = productSnap.data!.docs;

              if (allProductDocs.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('لسه مفيش أنواع مضافة في الدليل\nروح صفحة المنتجات وضيف الأنواع الأول',
                        textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                  ),
                );
              }

              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('categories').orderBy('name').snapshots(),
                builder: (context, catSnap) {
                  final categoryDocs = catSnap.data?.docs ?? [];

                  final productDocs = _selectedCategory == null
                      ? allProductDocs
                      : allProductDocs.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          return data['category'] == _selectedCategory;
                        }).toList();

                  double estimatedTotal = 0;
                  for (var doc in allProductDocs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final buyPrice = (data['buyPrice'] ?? 0).toDouble();
                    final qty = int.tryParse(_controllerFor(doc.id).text.trim()) ?? 0;
                    estimatedTotal += buyPrice * qty;
                  }

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: DropdownButtonFormField<String>(
                          value: _selectedSupplierId,
                          decoration: const InputDecoration(labelText: 'الشحنة دي من مين؟', border: OutlineInputBorder()),
                          items: supplierDocs.map((d) {
                            final sData = d.data() as Map<String, dynamic>;
                            return DropdownMenuItem(value: d.id, child: Text(sData['name'] ?? ''));
                          }).toList(),
                          onChanged: (v) {
                            setState(() {
                              _selectedSupplierId = v;
                              final match = supplierDocs.firstWhere((d) => d.id == v);
                              _selectedSupplierName = (match.data() as Map<String, dynamic>)['name'];
                            });
                          },
                        ),
                      ),
                      if (categoryDocs.isNotEmpty)
                        SizedBox(
                          height: 46,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                child: ChoiceChip(
                                  label: const Text('الكل'),
                                  selected: _selectedCategory == null,
                                  onSelected: (_) => setState(() => _selectedCategory = null),
                                ),
                              ),
                              ...categoryDocs.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final name = data['name'] ?? '';
                                final icon = data['icon'] ?? '📦';
                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                  child: ChoiceChip(
                                    label: Text('$icon $name'),
                                    selected: _selectedCategory == name,
                                    onSelected: (_) => setState(() => _selectedCategory = name),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      const Divider(height: 1),
                      Expanded(
                        child: productDocs.isEmpty
                            ? const Center(child: Text('مفيش أصناف في التصنيف ده', style: TextStyle(color: Colors.grey)))
                            : ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                itemCount: productDocs.length,
                                itemBuilder: (context, index) {
                                  final data = productDocs[index].data() as Map<String, dynamic>;
                                  final name = data['name'] ?? '';
                                  final currentQty = data['quantity'] ?? 0;
                                  final buyPrice = (data['buyPrice'] ?? 0).toDouble();
                                  final categoryIcon = data['categoryIcon'] ?? '📦';

                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      child: Row(
                                        children: [
                                          Text(categoryIcon, style: const TextStyle(fontSize: 20)),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            flex: 3,
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(name, style: const TextStyle(fontWeight: FontWeight.w500)),
                                                Text('شراء ${buyPrice.toStringAsFixed(0)} ج.م | معاك دلوقتي: $currentQty',
                                                    style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          SizedBox(
                                            width: 80,
                                            child: TextField(
                                              controller: _controllerFor(productDocs[index].id),
                                              keyboardType: TextInputType.number,
                                              textAlign: TextAlign.center,
                                              onChanged: (_) => setState(() {}),
                                              decoration: const InputDecoration(hintText: '0', isDense: true, border: OutlineInputBorder()),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(border: Border(top: BorderSide(color: Colors.grey.shade300))),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('تكلفة الشحنة التقديرية (كل التصنيفات)', style: TextStyle(fontSize: 12)),
                                Text('${estimatedTotal.toStringAsFixed(0)} ج.م', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _paidController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(labelText: 'المدفوع للمورد الآن', suffixText: 'ج.م', border: OutlineInputBorder(), isDense: true),
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton(
                                onPressed: _isSaving ? null : () => _confirmShipment(allProductDocs, estimatedTotal),
                                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0891B2)),
                                child: _isSaving
                                    ? const CircularProgressIndicator(color: Colors.white)
                                    : const Text('تأكيد الاستلام', style: TextStyle(color: Colors.white, fontSize: 16)),
                              ),
                            ),
                          ],
                        ),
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

  Future<void> _confirmShipment(List<QueryDocumentSnapshot> productDocs, double estimatedTotal) async {
    if (_selectedSupplierId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختار المورد الأول')));
      return;
    }

    final items = <Map<String, dynamic>>[];
    for (var doc in productDocs) {
      final qty = int.tryParse(_controllers[doc.id]?.text.trim() ?? '') ?? 0;
      if (qty > 0) {
        final data = doc.data() as Map<String, dynamic>;
        final buyPrice = (data['buyPrice'] ?? 0).toDouble();
        items.add({
          'productId': doc.id,
          'name': data['name'] ?? '',
          'quantity': qty,
          'buyPrice': buyPrice,
          'total': buyPrice * qty,
        });
      }
    }

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('محدّتش أي كمية لسه')));
      return;
    }

    final paid = double.tryParse(_paidController.text.trim()) ?? 0;
    final remaining = estimatedTotal - paid;

    setState(() => _isSaving = true);

    try {
      final batch = FirebaseFirestore.instance.batch();

      final shipmentRef = FirebaseFirestore.instance.collection('shipments').doc();
      batch.set(shipmentRef, {
        'supplierId': _selectedSupplierId,
        'supplierName': _selectedSupplierName,
        'items': items,
        'total': estimatedTotal,
        'paid': paid,
        'remaining': remaining,
        'createdAt': FieldValue.serverTimestamp(),
      });

      for (var item in items) {
        final productRef = FirebaseFirestore.instance.collection('products').doc(item['productId']);
        batch.update(productRef, {'quantity': FieldValue.increment(item['quantity'])});
      }

      if (remaining > 0) {
        final supplierRef = FirebaseFirestore.instance.collection('suppliers').doc(_selectedSupplierId);
        batch.update(supplierRef, {'totalDebt': FieldValue.increment(remaining)});
      }

      await batch.commit();

      for (var c in _controllers.values) {
        c.clear();
      }
      _paidController.text = '0';

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم استلام ${items.length} نوع بنجاح')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حصل خطأ: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}