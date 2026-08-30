import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'constants.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('دليل المنتجات'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('categories').orderBy('name').snapshots(),
            builder: (context, catSnapshot) {
              final categories = catSnapshot.data?.docs ?? [];
              if (categories.isEmpty) return const SizedBox.shrink();

              return Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      child: ChoiceChip(
                        label: const Text('الكل'),
                        selected: _selectedCategory == null,
                        onSelected: (_) => setState(() => _selectedCategory = null),
                      ),
                    ),
                    ...categories.map((doc) {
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
              );
            },
          ),
          const Divider(height: 1),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('products').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('حصل خطأ: ${snapshot.error}'));
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var docs = snapshot.data?.docs ?? [];

                if (_selectedCategory != null) {
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    return data['category'] == _selectedCategory;
                  }).toList();
                }

                if (docs.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('لسه مفيش أصناف في الدليل\nدوس على + عشان تضيف أول صنف',
                          textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final docId = docs[index].id;
                    final name = data['name'] ?? '';
                    final buyPrice = (data['buyPrice'] ?? 0).toDouble();
                    final sellPrice = (data['sellPrice'] ?? 0).toDouble();
                    final quantity = data['quantity'] ?? 0;
                    final categoryIcon = data['categoryIcon'] ?? '📦';
                    final category = data['category'] ?? '';
                    final unit = data['unit'] ?? 'قطعة';
                    final supplierName = data['supplierName'] ?? '';

                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Row(
                          children: [
                            Text(categoryIcon, style: const TextStyle(fontSize: 26)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$category  •  $unit${supplierName.isNotEmpty ? "  •  $supplierName" : ""}',
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'شراء: ${buyPrice.toStringAsFixed(0)} ج.م  |  بيع: ${sellPrice.toStringAsFixed(0)} ج.م',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'الكمية الحالية: $quantity',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: quantity <= 2 ? Colors.red : Colors.teal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                              onPressed: () => showDialog(context: context, builder: (_) => _ProductFormDialog(docId: docId, existingData: data)),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                              onPressed: () => _showDeleteDialog(context, docId, name),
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
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF0891B2),
        onPressed: () => showDialog(context: context, builder: (_) => const _ProductFormDialog()),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, String docId, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الصنف'),
        content: Text('متأكد عايز تحذف "$name" من الدليل؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('products').doc(docId).delete();
              Navigator.pop(context);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _ProductFormDialog extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? existingData;

  const _ProductFormDialog({this.docId, this.existingData});

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  late TextEditingController _nameController;
  late TextEditingController _buyPriceController;
  late TextEditingController _sellPriceController;
  String? _selectedCategory;
  String? _selectedCategoryIcon;
  late String _selectedUnit;
  String? _selectedSupplierId;
  String? _selectedSupplierName;

  @override
  void initState() {
    super.initState();
    final data = widget.existingData;
    _nameController = TextEditingController(text: data?['name'] ?? '');
    _buyPriceController = TextEditingController(text: data != null ? (data['buyPrice'] ?? 0).toString() : '');
    _sellPriceController = TextEditingController(text: data != null ? (data['sellPrice'] ?? 0).toString() : '');
    _selectedCategory = data?['category'];
    _selectedCategoryIcon = data?['categoryIcon'];
    _selectedUnit = data?['unit'] ?? kUnits.first;
    _selectedSupplierId = data?['supplierId'];
    _selectedSupplierName = data?['supplierName'];
  }

  void _showAddCategoryDialog() {
    final nameController = TextEditingController();
    final iconController = TextEditingController(text: '📦');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تصنيف جديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'اسم التصنيف (مثال: فراي داي)')),
            TextField(controller: iconController, decoration: const InputDecoration(labelText: 'إيموجي مميز له')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final icon = iconController.text.trim().isEmpty ? '📦' : iconController.text.trim();
              await FirebaseFirestore.instance.collection('categories').add({'name': name, 'icon': icon, 'createdAt': FieldValue.serverTimestamp()});
              setState(() {
                _selectedCategory = name;
                _selectedCategoryIcon = icon;
              });
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('إضافة واختيار'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.docId != null;

    return AlertDialog(
      title: Text(isEdit ? 'تعديل الصنف' : 'إضافة صنف جديد للدليل'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'اسم الصنف')),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('categories').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                final categoryDocs = snapshot.data?.docs ?? [];
                return Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: const InputDecoration(labelText: 'التصنيف'),
                        items: categoryDocs.map((d) {
                          final cData = d.data() as Map<String, dynamic>;
                          return DropdownMenuItem(value: cData['name'] as String, child: Text('${cData['icon']} ${cData['name']}'));
                        }).toList(),
                        onChanged: (v) {
                          final match = categoryDocs.firstWhere((d) => (d.data() as Map<String, dynamic>)['name'] == v);
                          setState(() {
                            _selectedCategory = v;
                            _selectedCategoryIcon = (match.data() as Map<String, dynamic>)['icon'];
                          });
                        },
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle, color: Color(0xFF0891B2)),
                      onPressed: _showAddCategoryDialog,
                      tooltip: 'تصنيف جديد',
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _selectedUnit,
              decoration: const InputDecoration(labelText: 'الوحدة'),
              items: kUnits.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
              onChanged: (v) => setState(() => _selectedUnit = v!),
            ),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('suppliers').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                final supplierDocs = snapshot.data?.docs ?? [];
                return DropdownButtonFormField<String?>(
                  value: _selectedSupplierId,
                  decoration: const InputDecoration(labelText: 'الشركة الموردة'),
                  items: [
                    const DropdownMenuItem<String?>(value: null, child: Text('بدون تحديد مورد رئيسي')),
                    ...supplierDocs.map((d) {
                      final sData = d.data() as Map<String, dynamic>;
                      return DropdownMenuItem<String?>(value: d.id, child: Text(sData['name'] ?? ''));
                    }),
                  ],
                  onChanged: (v) {
                    setState(() {
                      _selectedSupplierId = v;
                      if (v == null) {
                        _selectedSupplierName = null;
                      } else {
                        final match = supplierDocs.firstWhere((d) => d.id == v);
                        _selectedSupplierName = (match.data() as Map<String, dynamic>)['name'];
                      }
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _buyPriceController,
              decoration: const InputDecoration(labelText: 'سعر الشراء (من المورد)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _sellPriceController,
              decoration: const InputDecoration(labelText: 'سعر البيع (للعميل)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: () {
            final name = _nameController.text.trim();
            final buyPrice = double.tryParse(_buyPriceController.text.trim()) ?? 0;
            final sellPrice = double.tryParse(_sellPriceController.text.trim()) ?? 0;
            if (name.isEmpty) return;

            final payload = {
              'name': name,
              'buyPrice': buyPrice,
              'sellPrice': sellPrice,
              'category': _selectedCategory ?? '',
              'categoryIcon': _selectedCategoryIcon ?? '📦',
              'unit': _selectedUnit,
              'supplierId': _selectedSupplierId,
              'supplierName': _selectedSupplierName,
            };

            if (widget.docId != null) {
              FirebaseFirestore.instance.collection('products').doc(widget.docId).update(payload);
            } else {
              FirebaseFirestore.instance.collection('products').add({
                ...payload,
                'quantity': 0,
                'createdAt': FieldValue.serverTimestamp(),
              });
            }
            Navigator.pop(context);
          },
          child: Text(isEdit ? 'حفظ التعديل' : 'إضافة'),
        ),
      ],
    );
  }
}