import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class RepsScreen extends StatelessWidget {
  const RepsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المناديب والسيارة'),
        backgroundColor: const Color(0xFF0891B2),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('reps').orderBy('name').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;

          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('لسه مفيش مناديب مسجلين\nدوس + عشان تضيف أول مندوب',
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
              final email = data['email'] ?? '';
              final commissionPerUnit = (data['commissionPerUnit'] ?? 0).toDouble();
              final startDate = data['startDate'] as Timestamp?;
              final photoUrl = data['photoUrl'] as String?;

              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: const Color(0xFF0891B2),
                            backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                            child: photoUrl == null ? const Icon(Icons.person, color: Colors.white, size: 26) : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(data['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                if ((data['nationalId'] ?? '').toString().isNotEmpty)
                                  Text('رقم قومي: ${data['nationalId']}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                if ((data['phone'] ?? '').toString().isNotEmpty)
                                  Text(data['phone'], style: const TextStyle(fontSize: 11, color: Colors.grey)),
                                if (startDate != null)
                                  Text(
                                    'بدأ العمل: ${startDate.toDate().year}-${startDate.toDate().month.toString().padLeft(2, '0')}-${startDate.toDate().day.toString().padLeft(2, '0')}',
                                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue, size: 20),
                            onPressed: () => showDialog(context: context, builder: (_) => _RepFormDialog(docId: docId, existingData: data)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                            onPressed: () => _showDeleteDialog(context, docId, data['name'] ?? ''),
                          ),
                        ],
                      ),
                      const Divider(),
                      if (email.isEmpty)
                        const Text('لازم تضيف الإيميل بتاع تسجيل الدخول عشان نحسب العمولة', style: TextStyle(fontSize: 11, color: Colors.orange))
                      else
                        StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance.collection('invoices').where('createdBy', isEqualTo: email).snapshots(),
                          builder: (context, invSnap) {
                            int todayQty = 0;
                            final now = DateTime.now();
                            for (var doc in invSnap.data?.docs ?? []) {
                              final invData = doc.data() as Map<String, dynamic>;
                              final ts = invData['createdAt'] as Timestamp?;
                              if (ts == null) continue;
                              final d = ts.toDate();
                              if (d.year == now.year && d.month == now.month && d.day == now.day) {
                                final items = (invData['items'] as List?) ?? [];
                                for (var item in items) {
                                  todayQty += ((item['quantity'] ?? 0) as num).toInt();
                                }
                              }
                            }
                            final commissionToday = todayQty * commissionPerUnit;

                            return Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('كمية اليوم', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                      Text('$todayQty كرتونة', style: const TextStyle(fontWeight: FontWeight.w500)),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('عمولة الكرتونة', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                      Text('${commissionPerUnit.toStringAsFixed(2)} ج.م', style: const TextStyle(fontWeight: FontWeight.w500)),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('عمولة اليوم', style: TextStyle(fontSize: 11, color: Colors.grey)),
                                      Text('${commissionToday.toStringAsFixed(0)} ج.م',
                                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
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
        onPressed: () => showDialog(context: context, builder: (_) => const _RepFormDialog()),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, String docId, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف المندوب'),
        content: Text('متأكد عايز تحذف "$name"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              FirebaseFirestore.instance.collection('reps').doc(docId).delete();
              Navigator.pop(context);
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _RepFormDialog extends StatefulWidget {
  final String? docId;
  final Map<String, dynamic>? existingData;

  const _RepFormDialog({this.docId, this.existingData});

  @override
  State<_RepFormDialog> createState() => _RepFormDialogState();
}

class _RepFormDialogState extends State<_RepFormDialog> {
  late TextEditingController _nameController;
  late TextEditingController _nationalIdController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _commissionController;
  DateTime? _startDate;
  File? _pickedImage;
  String? _existingPhotoUrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final data = widget.existingData;
    _nameController = TextEditingController(text: data?['name'] ?? '');
    _nationalIdController = TextEditingController(text: data?['nationalId'] ?? '');
    _phoneController = TextEditingController(text: data?['phone'] ?? '');
    _emailController = TextEditingController(text: data?['email'] ?? '');
    _commissionController = TextEditingController(text: data != null ? (data['commissionPerUnit'] ?? 0).toString() : '');
    final ts = data?['startDate'] as Timestamp?;
    _startDate = ts?.toDate();
    _existingPhotoUrl = data?['photoUrl'];
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked != null) {
      setState(() => _pickedImage = File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.docId != null;

    return AlertDialog(
      title: Text(isEdit ? 'تعديل بيانات المندوب' : 'إضافة مندوب جديد'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 36,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage: _pickedImage != null
                      ? FileImage(_pickedImage!)
                      : (_existingPhotoUrl != null ? NetworkImage(_existingPhotoUrl!) as ImageProvider : null),
                  child: _pickedImage == null && _existingPhotoUrl == null
                      ? const Icon(Icons.add_a_photo, color: Colors.grey)
                      : null,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'اسم المندوب')),
            TextField(controller: _nationalIdController, decoration: const InputDecoration(labelText: 'الرقم القومي'), keyboardType: TextInputType.number),
            TextField(controller: _phoneController, decoration: const InputDecoration(labelText: 'رقم التليفون'), keyboardType: TextInputType.phone),
            TextField(controller: _emailController, decoration: const InputDecoration(labelText: 'إيميل تسجيل الدخول (لحساب العمولة)')),
            TextField(
              controller: _commissionController,
              decoration: const InputDecoration(labelText: 'عمولة الكرتونة الواحدة', suffixText: 'ج.م'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate ?? DateTime.now(),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                );
                if (picked != null) setState(() => _startDate = picked);
              },
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'تاريخ بداية الشغل', border: OutlineInputBorder()),
                child: Text(
                  _startDate == null
                      ? 'اختار التاريخ'
                      : '${_startDate!.year}-${_startDate!.month.toString().padLeft(2, '0')}-${_startDate!.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Text(isEdit ? 'حفظ' : 'إضافة'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      String? photoUrl = _existingPhotoUrl;

      if (_pickedImage != null) {
        final ref = FirebaseStorage.instance.ref().child('reps/${DateTime.now().millisecondsSinceEpoch}.jpg');
        await ref.putFile(_pickedImage!);
        photoUrl = await ref.getDownloadURL();
      }

      final payload = {
        'name': name,
        'nationalId': _nationalIdController.text.trim(),
        'phone': _phoneController.text.trim(),
        'email': _emailController.text.trim(),
        'commissionPerUnit': double.tryParse(_commissionController.text.trim()) ?? 0,
        'startDate': _startDate != null ? Timestamp.fromDate(_startDate!) : FieldValue.serverTimestamp(),
        'photoUrl': photoUrl,
      };

      if (widget.docId != null) {
        await FirebaseFirestore.instance.collection('reps').doc(widget.docId).update(payload);
      } else {
        await FirebaseFirestore.instance.collection('reps').add(payload);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('حصل خطأ: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}