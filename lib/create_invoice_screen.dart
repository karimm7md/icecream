import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class InvoiceItem {
  final String productId;
  final String name;
  final double price;
  final double buyPrice;
  int quantity;

  InvoiceItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.buyPrice,
    required this.quantity,
  });

  double get total => price * quantity;
}

class CreateInvoiceScreen extends StatefulWidget {
  final String? editDocId;
  final Map<String, dynamic>? editData;

  const CreateInvoiceScreen({super.key, this.editDocId, this.editData});

  @override
  State<CreateInvoiceScreen> createState() => _CreateInvoiceScreenState();
}

class _CreateInvoiceScreenState extends State<CreateInvoiceScreen> {
  String? _customerId;
  String _customerName = '';
  String _customerPhone = '';
  Stream<QuerySnapshot>? _lastVisitStream;

  final List<InvoiceItem> _items = [];
  final _discountController = TextEditingController(text: '0');
  final _paidController = TextEditingController(text: '0');
  bool _isSaving = false;

  bool get _isEditing => widget.editDocId != null;

  @override
  void initState() {
    super.initState();
    final data = widget.editData;
    if (data != null) {
      _customerId = data['customerId'];
      _customerName = data['customerName'] ?? '';
      _customerPhone = data['customerPhone'] ?? '';
      _discountController.text = (data['discountPercent'] ?? 0).toString();
      _paidController.text = (data['paid'] ?? 0).toString();
      final items = (data['items'] as List?) ?? [];
      for (var item in items) {
        _items.add(InvoiceItem(
          productId: item['productId'] ?? '',
          name: item['name'] ?? '',
          price: (item['price'] ?? 0).toDouble(),
          buyPrice: (item['buyPrice'] ?? 0).toDouble(),
          quantity: ((item['quantity'] ?? 1) as num).toInt(),
        ));
      }
    }
  }

  double get _subtotal => _items.fold(0, (sum, item) => sum + item.total);
  double get _discountPercent => double.tryParse(_discountController.text.trim()) ?? 0;
  double get _discountAmount => _subtotal * (_discountPercent / 100);
  double get _netTotal => _subtotal - _discountAmount;
  double get _paid => double.tryParse(_paidController.text.trim()) ?? 0;
  double get _remaining => _netTotal - _paid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'تعديل الفاتورة' : 'فاتورة جديدة'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text('العميل', style: TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 4),
          _buildCustomerPicker(),
          if (_customerId != null) _buildLastVisitInfo(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('الأصناف', style: TextStyle(fontSize: 13, color: Colors.grey)),
              TextButton.icon(
                onPressed: _openProductPicker,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('إضافة صنف'),
              ),
            ],
          ),
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('لسه مفيش أصناف مضافة', style: TextStyle(color: Colors.grey)),
            ),
          ..._items.map((item) => _buildItemRow(item)),
          const Divider(height: 32),
          _buildSummaryRow('الإجمالي', '${_subtotal.toStringAsFixed(2)} ج.م'),
          Row(
            children: [
              const Expanded(child: Text('خصم (%)')),
              SizedBox(
                width: 90,
                child: TextField(
                  controller: _discountController,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildSummaryRow('الصافي بعد الخصم', '${_netTotal.toStringAsFixed(2)} ج.م', bold: true),
          const SizedBox(height: 16),
          const Text('المدفوع الآن', style: TextStyle(fontSize: 13, color: Colors.grey)),
          const SizedBox(height: 4),
          TextField(
            controller: _paidController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(border: OutlineInputBorder(), suffixText: 'ج.م'),
          ),
          const SizedBox(height: 8),
          _buildSummaryRow(
            _remaining > 0 ? 'الباقي (آجل)' : 'الباقي',
            '${_remaining.toStringAsFixed(2)} ج.م',
            color: _remaining > 0 ? Colors.orange : Colors.green,
            bold: true,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveInvoice,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0891B2)),
              child: _isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(_isEditing ? 'حفظ التعديل' : 'حفظ الفاتورة', style: const TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerPicker() {
    return InkWell(
      onTap: _openCustomerPicker,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(6)),
        child: Row(
          children: [
            const Icon(Icons.person, color: Colors.grey),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _customerName.isEmpty ? 'اختار عميل' : _customerName,
                style: TextStyle(color: _customerName.isEmpty ? Colors.grey : Colors.black),
              ),
            ),
            const Icon(Icons.chevron_left, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  Widget _buildLastVisitInfo() {
    _lastVisitStream ??= FirebaseFirestore.instance
        .collection('invoices')
        .where('customerId', isEqualTo: _customerId)
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: _lastVisitStream,
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('أول فاتورة للعميل ده', style: TextStyle(fontSize: 11, color: Colors.blue)),
          );
        }

        final data = snapshot.data!.docs.first.data() as Map<String, dynamic>;
        final ts = data['createdAt'] as Timestamp?;
        if (ts == null) return const SizedBox.shrink();

        final lastDate = ts.toDate();
        final daysSince = DateTime.now().difference(lastDate).inDays;
        final dateStr = '${lastDate.year}-${lastDate.month.toString().padLeft(2, '0')}-${lastDate.day.toString().padLeft(2, '0')}';

        final isOld = daysSince >= 15;

        return Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isOld ? Colors.red.shade50 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Icon(isOld ? Icons.warning_amber : Icons.history, size: 16, color: isOld ? Colors.red : Colors.grey.shade700),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    isOld
                        ? 'آخر زيارة كانت من $daysSince يوم ($dateStr) — زمانها بقى!'
                        : 'آخر زيارة: $dateStr (من $daysSince يوم)',
                    style: TextStyle(fontSize: 12, color: isOld ? Colors.red.shade800 : Colors.grey.shade800),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildItemRow(InvoiceItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        title: Text(item.name),
        subtitle: Text('${item.price.toStringAsFixed(0)} ج.م × ${item.quantity}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline, size: 20),
              onPressed: () {
                setState(() {
                  if (item.quantity > 1) {
                    item.quantity--;
                  } else {
                    _items.remove(item);
                  }
                });
              },
            ),
            Text('${item.quantity}'),
            IconButton(
              icon: const Icon(Icons.add_circle_outline, size: 20),
              onPressed: () => setState(() => item.quantity++),
            ),
            Text('${item.total.toStringAsFixed(0)} ج.م', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: bold ? 15 : 13, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontSize: bold ? 16 : 14, fontWeight: bold ? FontWeight.bold : FontWeight.normal, color: color)),
        ],
      ),
    );
  }

  void _openCustomerPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _CustomerPickerSheet(
        onSelected: (id, name, phone) {
          setState(() {
            _customerId = id;
            _customerName = name;
            _customerPhone = phone;
            _lastVisitStream = null;
          });
        },
      ),
    );
  }

  void _openProductPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ProductPickerSheet(
        onSelected: (productId, name, price, buyPrice) {
          setState(() {
            final matches = _items.where((i) => i.productId == productId);
            if (matches.isNotEmpty) {
              matches.first.quantity++;
            } else {
              _items.add(InvoiceItem(productId: productId, name: name, price: price, buyPrice: buyPrice, quantity: 1));
            }
          });
        },
      ),
    );
  }

  Future<void> _saveInvoice() async {
    if (_customerName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اختار عميل الأول')));
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ضيف صنف واحد على الأقل')));
      return;
    }

    setState(() => _isSaving = true);

    try {
      final batch = FirebaseFirestore.instance.batch();

      if (_isEditing) {
        final oldData = widget.editData!;
        final oldItems = (oldData['items'] as List?) ?? [];
        final oldCustomerId = oldData['customerId'] as String?;
        final oldRemaining = (oldData['remaining'] ?? 0).toDouble();

        for (var item in oldItems) {
          final productId = item['productId'];
          if (productId == null || productId.toString().isEmpty) continue;
          final qty = ((item['quantity'] ?? 0) as num).toInt();
          final productRef = FirebaseFirestore.instance.collection('products').doc(productId);
          batch.update(productRef, {'quantity': FieldValue.increment(qty)});
        }

        if (oldRemaining > 0 && oldCustomerId != null) {
          final oldCustomerRef = FirebaseFirestore.instance.collection('customers').doc(oldCustomerId);
          batch.update(oldCustomerRef, {'totalDebt': FieldValue.increment(-oldRemaining)});
        }

        for (final item in _items) {
          final productRef = FirebaseFirestore.instance.collection('products').doc(item.productId);
          batch.update(productRef, {'quantity': FieldValue.increment(-item.quantity)});
        }

        if (_remaining > 0 && _customerId != null) {
          final customerRef = FirebaseFirestore.instance.collection('customers').doc(_customerId);
          batch.update(customerRef, {'totalDebt': FieldValue.increment(_remaining)});
        }

        final invoiceRef = FirebaseFirestore.instance.collection('invoices').doc(widget.editDocId);
        batch.update(invoiceRef, {
          'customerId': _customerId,
          'customerName': _customerName,
          'customerPhone': _customerPhone,
          'items': _items
              .map((i) => {
                    'productId': i.productId,
                    'name': i.name,
                    'price': i.price,
                    'buyPrice': i.buyPrice,
                    'quantity': i.quantity,
                    'total': i.total,
                  })
              .toList(),
          'subtotal': _subtotal,
          'discountPercent': _discountPercent,
          'discountAmount': _discountAmount,
          'total': _netTotal,
          'paid': _paid,
          'remaining': _remaining,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        await batch.commit();
      } else {
        final counterRef = FirebaseFirestore.instance.collection('meta').doc('invoiceCounter');
        final invoiceNumber = await FirebaseFirestore.instance.runTransaction<int>((tx) async {
          final snap = await tx.get(counterRef);
          final current = (snap.data()?['count'] ?? 0) as int;
          final next = current + 1;
          tx.set(counterRef, {'count': next});
          return next;
        });

        final invoiceRef = FirebaseFirestore.instance.collection('invoices').doc();
        batch.set(invoiceRef, {
          'invoiceNumber': invoiceNumber,
          'customerId': _customerId,
          'customerName': _customerName,
          'customerPhone': _customerPhone,
          'items': _items
              .map((i) => {
                    'productId': i.productId,
                    'name': i.name,
                    'price': i.price,
                    'buyPrice': i.buyPrice,
                    'quantity': i.quantity,
                    'total': i.total,
                  })
              .toList(),
          'subtotal': _subtotal,
          'discountPercent': _discountPercent,
          'discountAmount': _discountAmount,
          'total': _netTotal,
          'paid': _paid,
          'remaining': _remaining,
          'createdAt': FieldValue.serverTimestamp(),
          'createdBy': FirebaseAuth.instance.currentUser?.email ?? '',
        });

        for (final item in _items) {
          final productRef = FirebaseFirestore.instance.collection('products').doc(item.productId);
          batch.update(productRef, {'quantity': FieldValue.increment(-item.quantity)});
        }

        if (_remaining > 0 && _customerId != null) {
          final customerRef = FirebaseFirestore.instance.collection('customers').doc(_customerId);
          batch.update(customerRef, {'totalDebt': FieldValue.increment(_remaining)});
        }

        await batch.commit();
      }

      if (mounted) {
        Navigator.pop(context);
        if (_isEditing) Navigator.pop(context);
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

class _CustomerPickerSheet extends StatefulWidget {
  final Function(String id, String name, String phone) onSelected;

  const _CustomerPickerSheet({required this.onSelected});

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  final _searchController = TextEditingController();
  bool _showAddForm = false;
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 16, right: 16, top: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('اختار عميل', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  TextButton.icon(
                    onPressed: () => setState(() => _showAddForm = !_showAddForm),
                    icon: const Icon(Icons.add),
                    label: const Text('عميل جديد'),
                  ),
                ],
              ),
              if (_showAddForm) ...[
                const SizedBox(height: 8),
                TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'اسم العميل / المحل')),
                TextField(controller: _phoneController, decoration: const InputDecoration(labelText: 'رقم التليفون'), keyboardType: TextInputType.phone),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = _nameController.text.trim();
                      if (name.isEmpty) return;
                      final doc = await FirebaseFirestore.instance.collection('customers').add({
                        'name': name,
                        'phone': _phoneController.text.trim(),
                        'totalDebt': 0,
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                      widget.onSelected(doc.id, name, _phoneController.text.trim());
                      if (mounted) Navigator.pop(context);
                    },
                    child: const Text('إضافة واختيار'),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث بالاسم...', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('customers').orderBy('name').snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                      final query = _searchController.text.trim();
                      final docs = snapshot.data!.docs.where((d) {
                        final name = (d.data() as Map<String, dynamic>)['name'] ?? '';
                        return query.isEmpty || name.toString().contains(query);
                      }).toList();

                      if (docs.isEmpty) {
                        return const Center(child: Text('مفيش عملاء، ضيف واحد جديد', style: TextStyle(color: Colors.grey)));
                      }

                      return ListView.builder(
                        controller: scrollController,
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final data = docs[index].data() as Map<String, dynamic>;
                          return ListTile(
                            leading: const Icon(Icons.store),
                            title: Text(data['name'] ?? ''),
                            subtitle: Text(data['phone'] ?? ''),
                            onTap: () {
                              widget.onSelected(docs[index].id, data['name'] ?? '', data['phone'] ?? '');
                              Navigator.pop(context);
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ProductPickerSheet extends StatelessWidget {
  final Function(String id, String name, double price, double buyPrice) onSelected;

  const _ProductPickerSheet({required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize: 0.9,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text('اختار صنف', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('products').orderBy('name').snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final docs = snapshot.data!.docs;
                    if (docs.isEmpty) {
                      return const Center(child: Text('مفيش منتجات مضافة لسه', style: TextStyle(color: Colors.grey)));
                    }
                    return ListView.builder(
                      controller: scrollController,
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data() as Map<String, dynamic>;
                        final qty = (data['quantity'] ?? 0);
                        return ListTile(
                          leading: const Icon(Icons.icecream, color: Colors.blue),
                          title: Text(data['name'] ?? ''),
                          subtitle: Text('السعر: ${data['sellPrice']} ج.م | متاح: $qty'),
                          onTap: () {
                            onSelected(docs[index].id, data['name'] ?? '', (data['sellPrice'] ?? 0).toDouble(), (data['buyPrice'] ?? 0).toDouble());
                            Navigator.pop(context);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}